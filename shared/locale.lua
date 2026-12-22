function L(key, ...)
    local lang = Config.Locale or 'de'
    local dict = (Locales and Locales[lang]) or (Locales and Locales['en']) or {}
    local str = dict[key] or (Locales and Locales['en'] and Locales['en'][key]) or key
    if select('#', ...) > 0 then
        local ok, res = pcall(string.format, str, ...)
        return ok and res or str
    end
    return str
end
