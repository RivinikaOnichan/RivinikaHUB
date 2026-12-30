--[[ ═══════════════════════════════════════════════════════════════════
     KAITUN NOKEY LOADER  (chạy thay cho dòng loadstring cuối của bạn)

     CÁCH DÙNG
     - Lần đầu: cứ nhập key thật như bình thường (hoặc dán vào ["Key"] ở dưới).
       Tool sẽ tự ghi lại phản hồi "key hợp lệ" của server.
     - Từ lần sau: KHÔNG CẦN KEY. Tool tự trả lại phản hồi hợp lệ đó,
       script tưởng key đúng và chạy luôn.
     - Muốn xem tool đang làm gì: đổi Debug = true ở dưới.
     - Muốn xoá dữ liệu đã lưu: delfile("kaitun_nokey_cache.json")

     Nếu server đổi API (script lại hỏi key), xoá cache rồi chạy lại 1 lần với key thật.
   ═══════════════════════════════════════════════════════════════════ ]]

getgenv().Configs = {
    ["Key"] = ""; -- Để trống để dùng key đã lưu hoặc nhập qua UI
    ["Quest"] = {
        ["Evo Race V1"] = true;
        ["Evo Race V2"] = true;
        ["RGB Haki"] = true;
        ["Pull Lerver"] = true;
    };
    Sword = {
        "Dual-Headed Blade";
        "Smoke Admiral";
        "Wardens Sword";
        "Cutlass";
        "Katana";
        "Dual Katana";
        "Triple Katana";
        "Iron Mace";
        "Saber";
        "Pole (1st Form)";
        "Gravity Blade";
        "Longsword";
        "Rengoku";
        "Midnight Blade";
        "Soul Cane";
        "Bisento";
        "Yama";
        "Tushita";
        "Cursed Dual Katana";
    };
    Gun = {
        "Skull Guitar";
        "Kabucha";
        "Venom Bow";
        "Musket";
        "Flintlock";
        "Refined Slingshot";
        "Magma Blaster";
        "Dual Flintlock";
        "Cannon";
        "Bizarre Revolver";
        "Bazooka";
    };
    ["Auto Active Race V4"] = true;
    ["FPS Limit"] = 60;
    ["Auto Load"] = true;
    ["Boost FPS"] = true;
    ["Hop Fruits"] = true;
    ["Hop Near"] = {Enabled = false; Distance = 500;};
    ["Webhook"] = {
        ["URL"] = "";
        ["Interval"] = 300;
    };
};

-- ═══════════════════ PHẦN NOKEY (từ đây trở xuống là tool) ═══════════════════

local GENV = getgenv()
local CFG = GENV.KaitunNokey or {
    Debug     = false,                     -- true = in ra mọi request để soi
    CacheFile = "kaitun_nokey_cache.json",
    ForceAuth = {},                        -- thêm "domain.com/path" nếu tool không tự nhận ra endpoint key
    AutoFillKey = true,
    Bypass    = true,                      -- false = tắt giả lập, chạy như script gốc
}
GENV.KaitunNokey = CFG

local HttpService = game:GetService("HttpService")
local SCRIPT_URL = "https://cdnrealkidhub.pages.dev/kaitun.lua"

local function log(...)
    if CFG.Debug then
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        print("[NOKEY] " .. table.concat(parts, " "))
    end
end

-- ── cache ────────────────────────────────────────────────────────────
local hasFile = (type(writefile) == "function") and (type(readfile) == "function")

local cache = {}
do
    if hasFile then
        local ok, raw = pcall(readfile, CFG.CacheFile)
        if ok and type(raw) == "string" and #raw > 1 then
            local ok2, t = pcall(function() return HttpService:JSONDecode(raw) end)
            if ok2 and type(t) == "table" then cache = t end
        end
    end
end

local function saveCache()
    if not hasFile then return end
    pcall(function() writefile(CFG.CacheFile, HttpService:JSONEncode(cache)) end)
end

-- ── nhận diện request xác thực key ───────────────────────────────────
local AUTH_WORDS = {"key", "auth", "check", "valid", "licen", "hwid",
                    "verif", "token", "whitelist", "login", "access", "activat"}

local function norm(url)
    if type(url) ~= "string" then return nil end
    local s = url:gsub("^%s+", ""):gsub("%s+$", "")
    s = s:gsub("^[Hh][Tt][Tt][Pp][Ss]?://", "")
    s = s:gsub("[?#].*$", "")
    return s:lower()
end

local function isAuthUrl(url)
    if type(url) ~= "string" then return false end
    local n = norm(url) or ""
    local full = url:lower()
    for _, w in ipairs(AUTH_WORDS) do
        if n:find(w, 1, true) then return true end
    end
    for _, p in ipairs({ "key=", "key%3d", "apikey", "api_key", "license=", "token=", "hwid=" }) do
        if full:find(p, 1, true) then return true end
    end
    for _, w in ipairs(CFG.ForceAuth) do
        if n:find((tostring(w)):lower(), 1, true) then return true end
    end
    return false
end

local BAD_WORDS = {"invalid", "expired", "incorrect", "not found", "notfound",
                   "denied", "unauthorized", "hết hạn", "không hợp lệ", "sai key",
                   "wrong", "false"}

local function looksValid(body)
    if type(body) ~= "string" or #body == 0 then return false end
    if #body > 4000 then return false end
    local lb = body:lower()
    for _, w in ipairs(BAD_WORDS) do
        if lb:find(w, 1, true) then return false end
    end
    return true
end

local MARK_WORDS = { "valid", "status", "success", '"ok"', "expire", "plan", "auth", "token", "true" }

local function authLike(body)
    if type(body) ~= "string" or #body < 4 or #body > 700 then return false end
    local lb = body:lower()
    for _, w in ipairs(MARK_WORDS) do
        if lb:find(w, 1, true) then return true end
    end
    return false
end

local function looksLikeCode(b)
    if b:find("loadstring", 1, true) then return true end
    if b:find("function(", 1, true) then return true end
    if b:find("local ", 1, true) and b:find("end", 1, true) then return true end
    return false
end

local function extractKey(url, body)
    local src = (type(url) == "string" and url or "") .. " " .. (type(body) == "string" and body or "")
    local pats = {
        "[?&][Kk]ey=([^&%s\"']+)", "[?&]api[Kk]ey=([^&%s\"']+)",
        "[?&]license=([^&%s\"']+)", "[?&]token=([^&%s\"']+)",
        "[\"'][Kk]ey[\"']%s*:%s*[\"']([^\"']+)[\"']",
    }
    for _, p in ipairs(pats) do
        local v = src:match(p)
        if v and #v > 3 then return v end
    end
end

local function record(url, body, respBody)
    local n = norm(url)
    if not n or type(respBody) ~= "string" then return end
    if n:find("%.lua$") or looksLikeCode(respBody) then return end   -- không cache chính script
    if not isAuthUrl(url) and not authLike(respBody) then return end
    if not looksValid(respBody) then
        log("bỏ qua (response không hợp lệ):", n)
        return
    end
    local k = extractKey(url, body)
    cache[n] = { url = url, resp = respBody, kind = "auth", key = k }
    if k and CFG.AutoFillKey then
        GENV.__KaitunSavedKey = k
        local c = GENV.Configs
        if type(c) == "table" and (c.Key == nil or c.Key == "") then c.Key = k end
        if GENV.Key == nil then GENV.Key = k end
        log("đã lưu key:", k)
    end
    saveCache()
    log("đã lưu phản hồi hợp lệ:", n, "(" .. #respBody .. " bytes)")
end

local function replay(url)
    if CFG.Bypass == false then return nil end
    local n = norm(url)
    if not n then return nil end
    local c = cache[n]
    if c and c.kind == "auth" and type(c.resp) == "string" then
        log("trả lại phản hồi đã lưu (không gửi request):", n)
        return c.resp
    end
end

-- ── hook các hàm HTTP ────────────────────────────────────────────────
local hooked = 0

local function wrapGet(origPass)
    return function(_, url, ...)
        local hit = replay(url)
        if hit then return hit end
        local a, b = origPass(url, ...)
        log("GET", url)
        record(url, nil, a)
        return a, b
    end
end

local function wrapPost(origPass)
    return function(_, url, body, ...)
        local hit = replay(url)
        if hit then return hit end
        local a, b = origPass(url, body, ...)
        log("POST", url, tostring(body):sub(1, 120))
        record(url, body, a)
        return a, b
    end
end

-- 1) hookfunction (executor hỗ trợ thì dùng, nhẹ nhất)
local doneInstance = false
if type(hookfunction) == "function" and type(game.HttpGet) == "function" then
    local ok1 = pcall(function()
        local oldGet = game.HttpGet
        hookfunction(oldGet, function(self, url, ...)
            local hit = replay(url)
            if hit then return hit end
            local a, b = oldGet(self, url, ...)
            log("GET", url); record(url, nil, a)
            return a, b
        end)
    end)
    local ok2 = pcall(function()
        local oldPost = game.HttpPost
        hookfunction(oldPost, function(self, url, body, ...)
            local hit = replay(url)
            if hit then return hit end
            local a, b = oldPost(self, url, body, ...)
            log("POST", url, tostring(body):sub(1, 120)); record(url, body, a)
            return a, b
        end)
    end)
    if ok1 or ok2 then doneInstance = true; hooked = hooked + 1; log("hook: hookfunction") end
end

-- 2) fallback: bẻ metatable của Instance
if not doneInstance and type(getrawmetatable) == "function" then
    local ok = pcall(function()
        local mt = getrawmetatable(game)
        if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
        mt = getrawmetatable(game)
        local oldIndex = mt.__index
        local nc = type(newcclosure) == "function" and newcclosure or function(f) return f end
        mt.__index = nc(function(self, k)
            local v = oldIndex(self, k)
            if type(v) ~= "function" then return v end
            if k == "HttpGet" or k == "HttpGetAsync" then
                return nc(function(_, url, ...)
                    local hit = replay(url)
                    if hit then return hit end
                    local a, b = v(_, url, ...)
                    log("GET", url); record(url, nil, a)
                    return a, b
                end)
            elseif k == "HttpPost" or k == "HttpPostAsync" then
                return nc(function(_, url, body, ...)
                    local hit = replay(url)
                    if hit then return hit end
                    local a, b = v(_, url, body, ...)
                    log("POST", url, tostring(body):sub(1, 120)); record(url, body, a)
                    return a, b
                end)
            elseif k == "GetAsync" or k == "PostAsync" then
                return nc(function(_, url, body, ...)
                    local hit = replay(url)
                    if hit then return hit end
                    local a, b = v(_, url, body, ...)
                    log(k, url); record(url, body, a)
                    return a, b
                end)
            end
            return v
        end)
        hooked = hooked + 1
        log("hook: metatable")
    end)
    if not ok then log("không hook được metatable") end
end

-- 2b) hook HttpService:GetAsync / PostAsync
if type(hookfunction) == "function" then
    pcall(function()
        local hs = game:GetService("HttpService")
        local oldGet = hs.GetAsync
        hookfunction(oldGet, function(self, url, ...)
            local hit = replay(url)
            if hit then return hit end
            local a, b = oldGet(self, url, ...)
            log("GetAsync", url); record(url, nil, a)
            return a, b
        end)
        local oldPost = hs.PostAsync
        hookfunction(oldPost, function(self, url, body, ...)
            local hit = replay(url)
            if hit then return hit end
            local a, b = oldPost(self, url, body, ...)
            log("PostAsync", url); record(url, body, a)
            return a, b
        end)
        hooked = hooked + 1
    end)
end

-- 3) hook các hàm request toàn cục (syn/fluxus/http_request/request...)
local function wrapRequestGlobal(orig)
    return function(t)
        if type(t) ~= "table" then return orig(t) end
        local url = t.Url or t.url or t.URL
        local body = t.Body or t.body or t.PostData
        local hit = replay(url)
        if hit then
            return {
                Success = true, StatusCode = 200, StatusMessage = "OK",
                Headers = { ["Content-Type"] = "application/json" },
                Body = hit,
            }
        end
        local res = orig(t)
        log("REQUEST", tostring(url))
        if type(res) == "table" then record(url, body, res.Body or res.body) end
        return res
    end
end

for _, name in ipairs({ "request", "http_request", "http.request", "syn.request",
                        "fluxus.request", "krnl.request", "http.get", "http.post" }) do
    local obj, field = nil, name
    if name:find("%.") then
        local a, b = name:match("^(.-)%.(.*)$")
        obj, field = GENV[a] or _G[a], b
        if obj == nil then obj = (type(rawget) == "function") and rawget(_G, a) or nil end
    end
    local target = obj or _G
    local ok, orig = pcall(function() return target[field] end)
    if ok and type(orig) == "function" then
        pcall(function() target[field] = wrapRequestGlobal(orig) end)
        hooked = hooked + 1
    end
end

-- ── khôi phục key đã lưu (nếu có) ────────────────────────────────────
if CFG.AutoFillKey then
    local saved = GENV.__KaitunSavedKey
    if not saved then
        for _, v in pairs(cache) do
            if v.kind == "auth" and v.key then saved = v.key; break end
        end
        GENV.__KaitunSavedKey = saved
    end
    if saved then
        local c = GENV.Configs
        if type(c) == "table" and (c.Key == nil or c.Key == "") then c.Key = saved end
        if GENV.Key == nil then GENV.Key = saved end
    end
end

log(("đã cài %d hook, cache: %d endpoint"):format(hooked, (function()
    local n = 0; for _ in pairs(cache) do n = n + 1 end; return n
end)()))

-- ── tải script gốc ───────────────────────────────────────────────────
local ok, src = pcall(function() return game:HttpGet(SCRIPT_URL) end)
if not ok or type(src) ~= "string" or #src < 100 then
    warn("[NOKEY] không tải được script gốc, thử lại sau")
    return
end

local fn, err = loadstring(src, "=kaitun")
if not fn then
    warn("[NOKEY] lỗi load: " .. tostring(err))
    return
end

local ok2, err2 = pcall(fn)
if not ok2 then
    warn("[NOKEY] script báo lỗi: " .. tostring(err2))
end
