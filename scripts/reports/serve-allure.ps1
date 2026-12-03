param(
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][int]$Port
)

$ErrorActionPreference = 'Stop'
$rootFull = (Resolve-Path -LiteralPath $Root).Path
if (-not $rootFull.EndsWith('\')) { $rootFull = $rootFull + '\' }

$types = @{
    '.html'  = 'text/html; charset=utf-8'
    '.js'    = 'application/javascript; charset=utf-8'
    '.css'   = 'text/css; charset=utf-8'
    '.json'  = 'application/json; charset=utf-8'
    '.png'   = 'image/png'
    '.svg'   = 'image/svg+xml'
    '.ico'   = 'image/x-icon'
    '.csv'   = 'text/csv; charset=utf-8'
    '.txt'   = 'text/plain; charset=utf-8'
    '.woff'  = 'font/woff'
    '.woff2' = 'font/woff2'
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        try {
            $rel = [Uri]::UnescapeDataString($ctx.Request.Url.LocalPath)
            if ([string]::IsNullOrWhiteSpace($rel) -or $rel -eq '/') { $rel = '/index.html' }
            $rel = $rel.TrimStart('/') -replace '/', '\'
            $full = [IO.Path]::GetFullPath((Join-Path $rootFull $rel))
            if (-not $full.StartsWith($rootFull, [StringComparison]::OrdinalIgnoreCase)) {
                $ctx.Response.StatusCode = 403
            } elseif (Test-Path -LiteralPath $full -PathType Leaf) {
                $bytes = [IO.File]::ReadAllBytes($full)
                $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
                if ($types.ContainsKey($ext)) { $ctx.Response.ContentType = $types[$ext] }
                else { $ctx.Response.ContentType = 'application/octet-stream' }
                $ctx.Response.ContentLength64 = $bytes.Length
                $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            } else {
                $ctx.Response.StatusCode = 404
            }
        } catch {
            try { $ctx.Response.StatusCode = 500 } catch {}
        } finally {
            try { $ctx.Response.Close() } catch {}
        }
    }
} finally {
    try { $listener.Stop() } catch {}
}
