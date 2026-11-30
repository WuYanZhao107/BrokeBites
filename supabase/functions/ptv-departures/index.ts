/**
 * ptv-departures：PTV Timetable API v3 的代理。
 *
 * 为什么需要代理：PTV 要求每个请求都用开发者密钥做 HMAC-SHA1 签名，
 * 密钥不能放进网页前端。这个函数在服务端签名，并把结果缓存 30 秒，
 * 多个用户查同一片区域只会请求 PTV 一次。
 *
 * 请求：GET /functions/v1/ptv-departures?lat=-37.81&lng=144.96
 * 返回：{ generatedAt, stops: [{ stopId, name, routeType, distanceMeters, departures: [...] }] }
 *
 * 需要设置的密钥（supabase secrets set ...）：
 *   PTV_DEV_ID   PTV 邮件里给的 Developer ID
 *   PTV_API_KEY  PTV 邮件里给的 API Key
 *
 * 部署：supabase functions deploy ptv-departures --no-verify-jwt
 */

const PTV_BASE_URL = "https://timetableapi.ptv.vic.gov.au";
const CACHE_TTL_MS = 30_000;
const MAX_CACHE_ENTRIES = 500;
const SEARCH_RADIUS_METERS = 600;
const MAX_STOPS = 5;
const DEPARTURES_PER_STOP = 4;

/** 0 火车, 1 电车, 2 巴士, 3 V/Line, 4 夜班巴士 */
type RouteType = 0 | 1 | 2 | 3 | 4;

// ---- PTV 原始响应（只声明用到的字段） ----

interface PtvStop {
  stop_id: number;
  stop_name: string;
  route_type: RouteType;
  stop_distance: number;
}

interface PtvStopsResponse {
  stops: PtvStop[];
}

interface PtvDeparture {
  route_id: number;
  direction_id: number;
  scheduled_departure_utc: string;
  estimated_departure_utc: string | null;
  platform_number: string | null;
}

interface PtvRoute {
  route_id: number;
  route_name: string;
  route_number: string;
}

interface PtvDirection {
  direction_id: number;
  direction_name: string;
}

interface PtvDeparturesResponse {
  departures: PtvDeparture[];
  routes?: Record<string, PtvRoute>;
  directions?: Record<string, PtvDirection>;
}

// ---- 返回给前端的结构（与 lib/models/transit.dart 对应） ----

interface DepartureDto {
  route: string;
  direction: string;
  departsAt: string;
  realtime: boolean;
  platform: string | null;
}

interface StopDto {
  stopId: number;
  name: string;
  routeType: RouteType;
  distanceMeters: number;
  departures: DepartureDto[];
}

interface ResponseBody {
  generatedAt: string;
  stops: StopDto[];
}

interface Credentials {
  devId: string;
  apiKey: string;
}

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
};

const cache = new Map<string, { expiresAt: number; body: ResponseBody }>();

function json(body: unknown, status = 200, extraHeaders: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8", ...extraHeaders },
  });
}

/** PTV 签名：对 "路径?查询参数"（含 devid）做 HMAC-SHA1，结果转大写十六进制。 */
async function sign(pathAndQuery: string, apiKey: string): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(apiKey),
    { name: "HMAC", hash: "SHA-1" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, encoder.encode(pathAndQuery));
  return Array.from(new Uint8Array(signature))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("")
    .toUpperCase();
}

async function ptvGet<T>(path: string, params: URLSearchParams, credentials: Credentials): Promise<T> {
  params.set("devid", credentials.devId);
  const pathAndQuery = `${path}?${params.toString()}`;
  const signature = await sign(pathAndQuery, credentials.apiKey);
  const response = await fetch(`${PTV_BASE_URL}${pathAndQuery}&signature=${signature}`);
  if (!response.ok) {
    throw new Error(`PTV responded ${response.status} for ${path}`);
  }
  return (await response.json()) as T;
}

async function fetchStopDepartures(stop: PtvStop, credentials: Credentials): Promise<StopDto> {
  const params = new URLSearchParams({ max_results: "3" });
  params.append("expand", "Route");
  params.append("expand", "Direction");

  const data = await ptvGet<PtvDeparturesResponse>(
    `/v3/departures/route_type/${stop.route_type}/stop/${stop.stop_id}`,
    params,
    credentials,
  );

  const now = Date.now();
  const departures = data.departures
    .map((departure): DepartureDto => {
      const route = data.routes?.[String(departure.route_id)];
      const direction = data.directions?.[String(departure.direction_id)];
      const realtime = departure.estimated_departure_utc !== null;
      return {
        route: route?.route_number || route?.route_name || "—",
        direction: direction?.direction_name ?? "",
        departsAt: departure.estimated_departure_utc ?? departure.scheduled_departure_utc,
        realtime,
        platform: departure.platform_number,
      };
    })
    // 去掉已经开走的班次（留 30 秒容差）
    .filter((departure) => Date.parse(departure.departsAt) > now - 30_000)
    .sort((a, b) => Date.parse(a.departsAt) - Date.parse(b.departsAt))
    .slice(0, DEPARTURES_PER_STOP);

  return {
    stopId: stop.stop_id,
    name: stop.stop_name.trim(),
    routeType: stop.route_type,
    distanceMeters: Math.round(stop.stop_distance),
    departures,
  };
}

async function buildResponse(lat: number, lng: number, credentials: Credentials): Promise<ResponseBody> {
  const params = new URLSearchParams({
    max_results: String(MAX_STOPS * 2),
    max_distance: String(SEARCH_RADIUS_METERS),
  });
  // 火车、电车、巴士
  for (const routeType of [0, 1, 2]) params.append("route_types", String(routeType));

  const { stops } = await ptvGet<PtvStopsResponse>(
    `/v3/stops/location/${lat},${lng}`,
    params,
    credentials,
  );

  const nearest = [...stops]
    .sort((a, b) => a.stop_distance - b.stop_distance)
    .slice(0, MAX_STOPS);

  // 单个站点失败不影响其他站点
  const results = await Promise.allSettled(
    nearest.map((stop) => fetchStopDepartures(stop, credentials)),
  );

  return {
    generatedAt: new Date().toISOString(),
    stops: results
      .filter((result): result is PromiseFulfilledResult<StopDto> => result.status === "fulfilled")
      .map((result) => result.value),
  };
}

function pruneCache(now: number): void {
  for (const [key, entry] of cache) {
    if (entry.expiresAt <= now) cache.delete(key);
  }
  while (cache.size > MAX_CACHE_ENTRIES) {
    const oldestKey = cache.keys().next().value;
    if (oldestKey === undefined) break;
    cache.delete(oldestKey);
  }
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeaders });
  if (request.method !== "GET") return json({ error: "Method not allowed" }, 405);

  const devId = Deno.env.get("PTV_DEV_ID");
  const apiKey = Deno.env.get("PTV_API_KEY");
  if (!devId || !apiKey) {
    return json({ error: "PTV credentials are not configured" }, 503);
  }

  const url = new URL(request.url);
  const lat = Number.parseFloat(url.searchParams.get("lat") ?? "");
  const lng = Number.parseFloat(url.searchParams.get("lng") ?? "");
  const inMelbourne = lat >= -38.5 && lat <= -37.4 && lng >= 144.4 && lng <= 145.6;
  if (!Number.isFinite(lat) || !Number.isFinite(lng) || !inMelbourne) {
    return json({ error: "lat/lng must be a point in Melbourne" }, 400);
  }

  // 坐标取 3 位小数（约 100 米格子），附近的请求共用缓存
  const roundedLat = Number(lat.toFixed(3));
  const roundedLng = Number(lng.toFixed(3));
  const cacheKey = `${roundedLat},${roundedLng}`;
  const now = Date.now();

  const cached = cache.get(cacheKey);
  if (cached && cached.expiresAt > now) {
    return json(cached.body, 200, { "Cache-Control": "public, max-age=30", "X-Cache": "HIT" });
  }

  try {
    const body = await buildResponse(roundedLat, roundedLng, { devId, apiKey });
    cache.set(cacheKey, { expiresAt: now + CACHE_TTL_MS, body });
    pruneCache(now);
    return json(body, 200, { "Cache-Control": "public, max-age=30", "X-Cache": "MISS" });
  } catch (error) {
    console.error("ptv-departures failed", error);
    return json({ error: "Upstream PTV request failed" }, 502);
  }
});
