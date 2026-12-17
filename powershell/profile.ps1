function analyze {
    Push-Location "C:\Users\RIAOZ851\analysis"
    try {
        .\.venv\Scripts\python.exe analyze_logs.py @args
    }
    finally {
        Pop-Location
    }
}

function ct {
  $out = "$env:USERPROFILE\.cursor\all_transcripts.md"
  Get-ChildItem "$env:USERPROFILE\.cursor\projects\*\agent-transcripts" -Recurse -Filter *.jsonl |
      Sort-Object LastWriteTime |
      ForEach-Object {
          "`n# CHAT $($_.BaseName)  ($($_.LastWriteTime.ToString('yyyy-MM-dd HH:mm')))  [$($_.Directory.Parent.Parent.Name)]`n"
          Get-Content $_.FullName | ForEach-Object {
              $o = $_ | ConvertFrom-Json
              foreach ($c in $o.message.content) {
                  if ($c.type -ne "text") { continue }
                  $t = $c.text
                  if ($o.role -eq "user" -and $t -match '(?s)<user_query>\s*(.*?)\s*</user_query>') { $t = $Matches[1] }
                  "## $($o.role.ToUpper())`n$t`n"
              }
          }
      } | Out-File $out -Encoding utf8
  nvim $out
}

function vi($name) {
  Set-Location ~\oneplatformmicro
  nvim "+Project $name"
}

function initlua {
  nvim "$env:LOCALAPPDATA\nvim\init.lua"
}

function cdlua {
  cd "$env:LOCALAPPDATA\nvim"
}

function lazypush($commit_msg) {
    git add *
    git commit -m "$commit_msg"
    git push
}

Set-PSReadLineOption -EditMode Emacs
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete




Import-Module posh-git
