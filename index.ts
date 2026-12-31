import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const allowedOrigin = "https://experiment9999999099-cmyk.github.io";
const corsHeaders = (origin: string | null) => ({
  ...(origin === allowedOrigin ? { "Access-Control-Allow-Origin": allowedOrigin, "Vary": "Origin" } : {}),
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS"
});
const json = (body: unknown, status = 200, origin: string | null = null) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders(origin), "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  const origin = req.headers.get("Origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders(origin) });
  if (req.method !== "POST") return json({ success: false, error: "Method not allowed" }, 405, origin);
  if (origin && origin !== allowedOrigin) return json({ success: false, error: "Origin not allowed." }, 403, origin);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const providerUrl = Deno.env.get("DREAM_IT_PROVIDER_URL");
  const providerKey = Deno.env.get("DREAM_IT_PROVIDER_API_KEY");
  if (!supabaseUrl || !anonKey || !serviceKey) return json({ success: false, error: "Dream It backend secrets are incomplete." }, 503, origin);
  if (!providerUrl || !providerKey) return json({ success: false, error: "No verified AI provider is configured yet. No credits were charged." }, 503, origin);

  const authHeader = req.headers.get("Authorization") || "";
  const token = authHeader.replace(/^Bearer\s+/i, "");
  if (!token) return json({ success: false, error: "Please sign in first." }, 401, origin);
  const userClient = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: `Bearer ${token}` } } });
  const { data: authData, error: authError } = await userClient.auth.getUser(token);
  if (authError || !authData.user) return json({ success: false, error: "Your session is invalid. Please sign in again." }, 401, origin);

  let body: any;
  try { body = await req.json(); } catch { return json({ success: false, error: "Invalid request body." }, 400, origin); }
  const mode = body?.mode;
  const prompt = String(body?.prompt || "").trim();
  const imageBase64 = body?.imageBase64;
  const imageMimeType = body?.imageMimeType;
  if (!['text','image'].includes(mode)) return json({ success: false, error: "Choose Text to 3D or Image to 3D." }, 400, origin);
  if (mode === 'text' && (!prompt || prompt.length > 1500)) return json({ success: false, error: "Enter a prompt up to 1,500 characters." }, 400, origin);
  if (mode === 'image' && (!imageBase64 || !['image/png','image/jpeg','image/webp'].includes(imageMimeType))) return json({ success: false, error: "Upload a PNG, JPG or WEBP image." }, 400, origin);
  if (typeof imageBase64 === 'string' && imageBase64.length > 7_000_000) return json({ success: false, error: "Image is too large. Use an image under 5 MB." }, 413, origin);

  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const dailyLimit = 2;
  const { data: reservation, error: reserveError } = await admin.rpc("reserve_dream_it_generation", {
    p_user_id: authData.user.id, p_mode: mode, p_prompt: prompt, p_daily_limit: dailyLimit
  });
  if (reserveError) return json({ success: false, error: reserveError.message }, 402, origin);
  const jobId = reservation.job_id;

  try {
    // Provider adapter contract: provider returns model_base64 or model_url containing a GLB.
    const providerResponse = await fetch(providerUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json", "Authorization": `Bearer ${providerKey}` },
      body: JSON.stringify({ mode, prompt, style: body.style || "realistic", quality: body.quality || "standard", imageBase64, imageMimeType, outputFormat: "glb" })
    });
    if (!providerResponse.ok) throw new Error(`AI provider returned HTTP ${providerResponse.status}.`);
    const result: any = await providerResponse.json();
    let bytes: Uint8Array;
    if (typeof result.model_base64 === "string") {
      const binary = atob(result.model_base64);
      bytes = Uint8Array.from(binary, c => c.charCodeAt(0));
    } else if (typeof result.model_url === "string" && result.model_url.startsWith("https://")) {
      const modelUrl = new URL(result.model_url);
      if (modelUrl.username || modelUrl.password || modelUrl.hostname === "localhost" || modelUrl.hostname.endsWith(".local")) {
        throw new Error("Provider returned an unsafe model URL.");
      }
      const modelResponse = await fetch(modelUrl.toString(), { redirect: "error" });
      if (!modelResponse.ok) throw new Error("Could not download the generated GLB from the provider.");
      const declaredSize = Number(modelResponse.headers.get("content-length") || 0);
      if (declaredSize > 50 * 1024 * 1024) throw new Error("Generated model exceeds the 50 MB limit.");
      bytes = new Uint8Array(await modelResponse.arrayBuffer());
    } else throw new Error("Provider response must contain model_base64 or model_url.");
    if (bytes.length < 12 || bytes.length > 50 * 1024 * 1024) throw new Error("Generated model is empty or exceeds the 50 MB limit.");
    // GLB magic bytes are 'glTF'.
    if (bytes[0] !== 0x67 || bytes[1] !== 0x6c || bytes[2] !== 0x54 || bytes[3] !== 0x46) throw new Error("Provider output is not a valid GLB file.");
    const outputPath = `${authData.user.id}/${jobId}.glb`;
    const { error: uploadError } = await admin.storage.from("3d-models").upload(outputPath, bytes, { contentType: "model/gltf-binary", upsert: false });
    if (uploadError) throw uploadError;
    const { data: newBalance, error: finishError } = await admin.rpc("finish_dream_it_generation", { p_job_id: jobId, p_status: "succeeded", p_output_path: outputPath, p_error: null });
    if (finishError) throw finishError;
    return json({ success: true, job_id: jobId, output_path: outputPath, credits: newBalance, daily_limit: dailyLimit }, 200, origin);
  } catch (error) {
    const message = error instanceof Error ? error.message : "Generation failed.";
    const { error: refundError } = await admin.rpc("finish_dream_it_generation", { p_job_id: jobId, p_status: "failed", p_output_path: null, p_error: message });
    if (refundError) {
      return json({ success: false, error: "Generation failed and the credit refund could not be confirmed. Contact the Dream It owner with job ID " + jobId + ".", refunded: false, job_id: jobId }, 502, origin);
    }
    return json({ success: false, error: message, refunded: true, job_id: jobId }, 502, origin);
  }
});
