<#
  imgup.ps1 —— 本地图片转公网直链（GitHub 图床）
  用法:
    .\imgup.ps1 -Path "C:\a.png","D:\b.jpg" [-Keep 50] [-NoPrune]
  输出: JSON（含 raw / jsdelivr 链接）
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true, Position = 0)][string[]]$Path,
  [int]$Keep = 50,
  [switch]$NoPrune,
  [string]$RepoDir = "C:\Users\19437\AgentTools\imgbed",
  [string]$Repo = "MrZh2025/imgbed",
  [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"

function Ensure-Repo {
  if (-not (Test-Path (Join-Path $RepoDir ".git"))) {
    if (Test-Path $RepoDir) { Remove-Item $RepoDir -Recurse -Force }
    git clone --depth 1 "https://github.com/$Repo.git" $RepoDir | Out-Null
  }
  Push-Location $RepoDir
  git config user.name  "MrZh2025"
  git config user.email "MrZh2025@users.noreply.github.com"
  $null = git pull --rebase --autostash 2>&1
  New-Item -ItemType Directory -Force -Path (Join-Path $RepoDir "images") | Out-Null
}

function Publish-Image([string]$src) {
  $item = Get-Item -LiteralPath $src
  $ext = $item.Extension.ToLower()
  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $rand  = -join ((48..57) + (97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
  $name  = "$stamp-$rand$ext"
  Copy-Item -LiteralPath $item.FullName -Destination (Join-Path $RepoDir "images\$name") -Force
  git add -- "images/$name" | Out-Null
  git commit -m "add: $($item.Name) -> images/$name" --no-verify | Out-Null
  return @{ ok = $true; file = $name; original = $item.Name; bytes = $item.Length }
}

function Prune-Images([int]$keep) {
  $all = Get-ChildItem (Join-Path $RepoDir "images") -File | Sort-Object Name -Descending
  if ($all.Count -le $keep) { return @() }
  $drop = $all | Select-Object -Skip $keep
  foreach ($f in $drop) { git rm --quiet -- "images/$($f.Name)" | Out-Null }
  git commit -m "prune: keep last $keep images" --no-verify | Out-Null
  return $drop.Name
}

Ensure-Repo
$results = @()
foreach ($p in $Path) { $results += (Publish-Image $p) }

$pushed = $false
$pushErr = $null
try {
  $out = git push origin $Branch 2>&1
  $pushed = ($LASTEXITCODE -eq 0)
  if (-not $pushed) { $pushErr = ($out | Out-String).Trim() }
} catch { $pushErr = $_.Exception.Message }

$pruned = @()
if (-not $NoPrune) {
  $pruned = Prune-Images $Keep
  if ($pruned.Count -gt 0) { git push origin $Branch 2>&1 | Out-Null }
}

$payload = foreach ($r in $results) {
  if ($r.ok) {
    [pscustomobject]@{
      ok       = $true
      file     = $r.file
      original = $r.original
      bytes    = $r.bytes
      raw      = "https://raw.githubusercontent.com/$Repo/$Branch/images/$($r.file)"
      jsdelivr = "https://cdn.jsdelivr.net/gh/$Repo@$Branch/images/$($r.file)"
    }
  }
}
Pop-Location
[pscustomobject]@{
  ok      = $pushed
  push    = $pushed
  pushErr = $pushErr
  pruned  = @($pruned)
  keep    = $Keep
  images  = @($payload)
} | ConvertTo-Json -Depth 6
