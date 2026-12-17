# 탐라길 AI 추천 테스트 서버 (내 컴퓨터 전용)
#
# 하는 일
#  1) 앱 파일(index.html 등)을 http://localhost:8787/ 로 보여 준다.
#  2) /config.js 를 "이 테스트 서버로 요청을 보내는 설정"으로 대신 내려 준다.
#     (저장소의 config.js는 건드리지 않는다.)
#  3) 앱이 POST /recommend 로 보낸 요청을 .aitest/req-<id>.json 파일로 내려놓고,
#     하위 에이전트가 .aitest/res-<id>.json 에 답을 써 주기를 기다렸다가 앱에 돌려준다.
#
# 실행:  powershell -ExecutionPolicy Bypass -File tools/ai-test-server.ps1
# 멈춤:  .aitest/stop-server 파일을 만들거나 Ctrl+C
#
# 안전: localhost에서만 열린다. 키는 쓰지 않는다. 다른 사이트에서 온 요청(Origin 불일치)은 거절한다.
param([int]$Port = 8787)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$queue = Join-Path $root '.aitest'
New-Item -ItemType Directory -Force -Path $queue | Out-Null
Get-ChildItem $queue -File -ErrorAction SilentlyContinue | Remove-Item -Force
$timeoutSec = 170
$maxPending = 2
$types = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript; charset=utf-8'; '.json'='application/json; charset=utf-8'; '.md'='text/markdown; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.png'='image/png'; '.jpg'='image/jpeg'; '.svg'='image/svg+xml' }
$testConfig = 'window.TAMRA_CONFIG = { ai: { enabled: true, provider: "proxy", endpoint: "http://localhost:' + $Port + '/recommend", model: "", systemPromptPath: "prompts/system-prompt.md", timeoutMs: 180000 } };'

function SendBytes($ctx, [int]$code, [string]$type, [byte[]]$bytes) {
  try {
    $r = $ctx.Response
    $r.StatusCode = $code; $r.ContentType = $type; $r.ContentLength64 = $bytes.Length
    $r.Headers.Add('Cache-Control', 'no-store')
    $r.OutputStream.Write($bytes, 0, $bytes.Length)
    $r.OutputStream.Close()
  } catch { }
}
function SendText($ctx, [int]$code, [string]$type, [string]$text) {
  SendBytes $ctx $code $type ([Text.Encoding]::UTF8.GetBytes($text))
}

function Handle($ctx) {
  $req = $ctx.Request
  $path = $req.Url.AbsolutePath
  if ($req.HttpMethod -eq 'POST' -and $path -eq '/recommend') {
    $origin = $req.Headers['Origin']
    if ($origin -and $origin -ne "http://localhost:$Port") { SendText $ctx 403 'application/json; charset=utf-8' '{"error":"forbidden origin"}'; return }
    if (($req.ContentType -as [string]) -notlike 'application/json*') { SendText $ctx 415 'application/json; charset=utf-8' '{"error":"json only"}'; return }
    if ($pending.Count -ge $maxPending) { SendText $ctx 429 'application/json; charset=utf-8' '{"error":"busy"}'; return }
    $sr = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
    $body = $sr.ReadToEnd()
    if ($body.Length -gt 300000) { SendText $ctx 413 'application/json; charset=utf-8' '{"error":"too large"}'; return }
    try { $null = $body | ConvertFrom-Json } catch { SendText $ctx 400 'application/json; charset=utf-8' '{"error":"bad json"}'; return }
    $id = [guid]::NewGuid().ToString('N')
    $tmp = Join-Path $queue "tmp-$id"
    [IO.File]::WriteAllText($tmp, $body, (New-Object Text.UTF8Encoding($false)))
    Move-Item $tmp (Join-Path $queue "req-$id.json")
    [void]$pending.Add(@{ id = $id; ctx = $ctx; start = (Get-Date) })
    Write-Host ("[{0}] 요청 접수 {1}" -f (Get-Date -Format 'HH:mm:ss'), $id)
    return
  }
  if ($req.HttpMethod -ne 'GET') { SendText $ctx 405 'text/plain; charset=utf-8' 'method not allowed'; return }
  if ($path -eq '/config.js') { SendText $ctx 200 $types['.js'] $testConfig; return }
  $rel = [Uri]::UnescapeDataString($path).TrimStart('/')
  if ($rel -eq '') { $rel = 'index.html' }
  if ($rel -match '(^|[/\\])\.' -or $rel -match '\.\.' -or $rel -like 'tools/*' -or $rel -like 'docs/*') { SendText $ctx 404 'text/plain; charset=utf-8' 'not found'; return }
  $ext = [IO.Path]::GetExtension($rel).ToLower()
  $full = Join-Path $root $rel
  if (-not $types.ContainsKey($ext) -or -not (Test-Path -LiteralPath $full -PathType Leaf)) { SendText $ctx 404 'text/plain; charset=utf-8' 'not found'; return }
  SendBytes $ctx 200 $types[$ext] ([IO.File]::ReadAllBytes($full))
}

$pending = New-Object System.Collections.ArrayList
$l = New-Object Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
$l.Start()
Write-Host "테스트 서버 시작: http://localhost:$Port/   (멈추려면 .aitest/stop-server 파일을 만드세요)"
$task = $l.GetContextAsync()
while ($true) {
  if ($task.Wait(300)) {
    $ctx = $task.Result
    $task = $l.GetContextAsync()
    try { Handle $ctx } catch { SendText $ctx 500 'text/plain; charset=utf-8' 'server error' }
  }
  for ($i = $pending.Count - 1; $i -ge 0; $i--) {
    $p = $pending[$i]
    $resFile = Join-Path $queue ("res-" + $p.id + ".json")
    if (Test-Path -LiteralPath $resFile) {
      $text = [IO.File]::ReadAllText($resFile, [Text.Encoding]::UTF8)
      SendText $p.ctx 200 'application/json; charset=utf-8' $text
      Remove-Item -LiteralPath $resFile, (Join-Path $queue ("req-" + $p.id + ".json")) -Force -ErrorAction SilentlyContinue
      Write-Host ("[{0}] 답 전달 {1}" -f (Get-Date -Format 'HH:mm:ss'), $p.id)
      $pending.RemoveAt($i)
    } elseif (((Get-Date) - $p.start).TotalSeconds -gt $timeoutSec) {
      SendText $p.ctx 504 'application/json; charset=utf-8' '{"error":"timeout"}'
      Remove-Item -LiteralPath (Join-Path $queue ("req-" + $p.id + ".json")) -Force -ErrorAction SilentlyContinue
      Write-Host ("[{0}] 시간 초과 {1}" -f (Get-Date -Format 'HH:mm:ss'), $p.id)
      $pending.RemoveAt($i)
    }
  }
  if (Test-Path -LiteralPath (Join-Path $queue 'stop-server')) { break }
}
$l.Stop()
Write-Host '테스트 서버를 멈췄습니다.'
