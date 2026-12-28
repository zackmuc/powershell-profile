# ThemeLib.ps1 - Theme-Suche, Download, Rendern, SVG -> WPF
# PROTOTYP: schreibt ausschliesslich nach ~\.posh-next. Das echte Profil, C:\_posh und die
# .posh_*-Dateien im Benutzerordner werden nur gelesen bzw. gar nicht angefasst.

# Immer lokal, auch wenn das Skript auf einem Netzlaufwerk liegt. Tests setzen POSHNEXT_DATA auf einen eigenen Ordner.
$DataDir    = if ($env:POSHNEXT_DATA) { $env:POSHNEXT_DATA } else { [IO.Path]::Combine($HOME, '.posh-next') }
$ThemeDir   = [IO.Path]::Combine($DataDir, 'themes')
$PreviewDir = [IO.Path]::Combine($DataDir, 'previews')
$DemoDir    = [IO.Path]::Combine($DataDir, 'demo', 'mein-projekt')
$LibFile    = [IO.Path]::Combine($DataDir, 'library.json')
$ActiveFile = [IO.Path]::Combine($DataDir, 'active.json')
foreach ($d in $ThemeDir, $PreviewDir, $DemoDir) { [void][IO.Directory]::CreateDirectory($d) }

# Sprache der Oberflaeche: gespeicherte Wahl, sonst wie Windows. Jeder Hintergrundauftrag liest sie neu.
$LangFile = [IO.Path]::Combine($DataDir, 'language.txt')
$Lang = if ([IO.File]::Exists($LangFile)) { [IO.File]::ReadAllText($LangFile).Trim() } elseif ((Get-UICulture).TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' }
function L([string]$De, [string]$En) { if ($Lang -eq 'en') { $En } else { $De } }

$ThemePattern = '\.omp\.(json|ya?ml|toml)$'
$ApiHeaders   = @{ 'User-Agent' = 'posh-theme-manager'; 'Accept' = 'application/vnd.github+json' }

function Get-TextHash([string]$Text) {
  $b = [Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Text))
  [Convert]::ToHexString($b, 0, 8).ToLowerInvariant()
}

# Die Kennung, unter der git eine Datei fuehrt: damit laesst sich Inhalt vergleichen, ohne ihn zu laden
function Get-BlobSha([string]$File) {
  $b = [IO.File]::ReadAllBytes($File); $h = [Text.Encoding]::ASCII.GetBytes("blob $($b.Length)`0")
  $all = [byte[]]::new($h.Length + $b.Length); $h.CopyTo($all, 0); $b.CopyTo($all, $h.Length)
  [Convert]::ToHexString([Security.Cryptography.SHA1]::HashData($all)).ToLowerInvariant()
}

function New-ThemeItem([string]$Name, [string]$Url, [string]$Author) {
  [pscustomobject]@{ Id = (Get-TextHash $Url); Name = ($Name -replace $ThemePattern, '' -replace '^\.', ''); Url = $Url; Author = $Author }
}

# Mitgelieferte Themes aus dem Ordner "themes" neben diesem Skript. Adresse "mitgeliefert/<datei>",
# damit sie auch nach dem Verschieben des Ordners gefunden werden.
$OwnDir = [IO.Path]::Combine($PSScriptRoot, 'themes')
function Get-OwnThemes {
  if ([IO.Directory]::Exists($OwnDir)) { foreach ($f in [IO.Directory]::GetFiles($OwnDir)) { $n = [IO.Path]::GetFileName($f); if ($n -match $ThemePattern) { New-ThemeItem $n "mitgeliefert/$n" 'mitgeliefert' } } }
}

# Holt alle Beitraege einer Diskussions-Kategorie. Mit angemeldetem "gh" in einem Rutsch,
# sonst ueber die oeffentlichen Webseiten.
function Get-DiscussionPosts([string]$Owner, [string]$Repo, [string]$Slug) {
  if ([bool](Get-Command gh -ErrorAction Ignore)) {
    try {
      $q = 'query($o:String!,$r:String!){repository(owner:$o,name:$r){discussionCategories(first:25){nodes{id slug}}}}'
      $id = ((gh api graphql -f "query=$q" -f "o=$Owner" -f "r=$Repo" 2>$null | ConvertFrom-Json).data.repository.discussionCategories.nodes | Where-Object slug -eq $Slug).id
      if ($id) {
        $q = 'query($o:String!,$r:String!,$id:ID!,$a:String){repository(owner:$o,name:$r){discussions(first:100,after:$a,categoryId:$id){pageInfo{hasNextPage endCursor} nodes{title url author{login} body}}}}'
        $after = $null
        do {
          $arg = @('-f', "query=$q", '-f', "o=$Owner", '-f', "r=$Repo", '-f', "id=$id"); if ($after) { $arg += '-f', "a=$after" }
          $d = (gh api graphql @arg 2>$null | ConvertFrom-Json).data.repository.discussions
          foreach ($n in $d.nodes) { [pscustomobject]@{ Title = $n.title; Url = $n.url; Author = $n.author.login; Body = $n.body } }
          $after = $d.pageInfo.endCursor
        } while ($d.pageInfo.hasNextPage)
        return
      }
    } catch {}
  }
  $nums = [Collections.Generic.List[string]]::new()
  for ($page = 1; $page -le 20; $page++) {
    $h = (Invoke-WebRequest "https://github.com/$Owner/$Repo/discussions/categories/${Slug}?page=$page" -TimeoutSec 30).Content
    $new = @([regex]::Matches($h, "data-hovercard-url=`"/$Owner/$Repo/discussions/(\d+)/hovercard") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique | Where-Object { $_ -notin $nums })
    if (-not $new.Count) { break }; $nums.AddRange([string[]]$new)
  }
  $nums | ForEach-Object -ThrottleLimit 6 -Parallel {
    $u = "https://github.com/$using:Owner/$using:Repo/discussions/$_"
    try { $h = (Invoke-WebRequest $u -TimeoutSec 30).Content } catch { return }
    $title = if ($h -match '<title>(.+?) · ') { [Net.WebUtility]::HtmlDecode($Matches[1]) } else { "Diskussion $_" }
    $author = if ($h -match 'class="author[^"]*"[^>]*>\s*([\w-]+)') { $Matches[1] } else { '' }
    $body = if ($h -match '(?s)js-comment-body[^>]*>(.*?)</td>') { $Matches[1] } else { '' }
    $body = $body -replace '(?s)<pre[^>]*>', "`n``````json`n" -replace '</pre>', "`n```````n" -replace '<a [^>]*href="([^"]+)"[^>]*>', ' $1 ' -replace '<[^>]+>', ''
    [pscustomobject]@{ Title = $title; Url = $u; Author = $author; Body = [Net.WebUtility]::HtmlDecode($body) }
  }
}

# Erkennt, was hinter einer URL steckt, und liefert alle Themes dort.
#   github.com/<user>/<repo>[/tree/<branch>/<ordner>]  -> ganzes Repo bzw. Ordner
#   github.com/<user>                                  -> alle Repos mit passendem Namen + Gists
#   github.com/topics/<thema>                          -> alle Repos der Themenseite, ohne exakte Kopien
#   gist.github.com/<user>  |  gist.github.com/<user>/<id>
#   github.com/<user>/<repo>/discussions/categories/<name> -> Links und eingefuegter Code
#   direkte Datei (.omp.json/.yaml/.toml), auch github.com/.../blob/...
#   beliebige Webseite                                 -> Links auf Theme-Dateien
function Find-Themes([string]$Url) {
  $u = $Url.Trim().TrimEnd('/')
  if ($u -notmatch '^https?://') { $u = "https://$u" }
  $items = [Collections.Generic.List[object]]::new()
  $kind = ''; $title = ''; $skipped = 0
  $hasGh = [bool](Get-Command gh -ErrorAction Ignore)
  # Mit angemeldetem gh: 5000 Abfragen je Stunde, sonst anonym nur 60
  $api = {
    param($p)
    $r = $null
    if ($hasGh) { $j = gh api $p 2>$null; if ($LASTEXITCODE -eq 0) { $r = $j | ConvertFrom-Json } }
    if ($null -eq $r) { $r = Invoke-RestMethod "https://api.github.com/$p" -Headers $ApiHeaders -TimeoutSec 30 }
    $r
  }
  $addGist = {
    param($g)
    foreach ($f in $g.files.PSObject.Properties.Value) {
      if ($f.filename -match $ThemePattern) {
        # Ohne Commit-Hash, damit die URL immer auf die neueste Fassung zeigt
        $raw = "https://gist.githubusercontent.com/$($g.owner.login)/$($g.id)/raw/$([Uri]::EscapeDataString($f.filename))"
        $items.Add((New-ThemeItem $f.filename $raw $g.owner.login))
      }
    }
  }
  $addRepo = {
    param($owner, $repo, $branch, $sub, $tree, $shas)
    if (-not $branch) { $branch = (& $api "repos/$owner/$repo").default_branch }
    if (-not $tree) { $tree = & $api "repos/$owner/$repo/git/trees/$([Uri]::EscapeDataString($branch))?recursive=1" }
    $files = @($tree.tree | Where-Object { $_.type -eq 'blob' -and $_.path -match $ThemePattern -and $_.path -notmatch '(^|/)(test|tests|testdata)/' })
    if ($sub) { $files = @($files | Where-Object { $_.path.StartsWith("$sub/") }) }
    foreach ($f in $files) {
      if ($null -ne $shas -and -not $shas.Add($f.sha)) { continue }   # gleicher Inhalt schon gesehen
      $p = ($f.path -split '/' | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
      $it = New-ThemeItem (Split-Path $f.path -Leaf) "https://raw.githubusercontent.com/$owner/$repo/$branch/$p" $owner
      $it | Add-Member Sha $f.sha; $items.Add($it)
    }
  }

  if ($u -match '^https?://github\.com/([^/]+)/([^/]+)/(?:blob|raw)/(.+)$') {
    $u = "https://raw.githubusercontent.com/$($Matches[1])/$($Matches[2])/$($Matches[3])"
  }

  if ($u -match "$($ThemePattern.TrimEnd('$'))(\?.*)?$") {
    $kind = 'Einzelnes Theme'; $title = [Uri]::UnescapeDataString(($u -split '[/?]' | Where-Object { $_ -match $ThemePattern } | Select-Object -Last 1))
    $author = if ($u -match 'githubusercontent\.com/([^/]+)/') { $Matches[1] } else { ([Uri]$u).Host }
    $items.Add((New-ThemeItem $title $u $author))
  }
  elseif ($u -match '^https?://gist\.github\.com/([^/]+)/([0-9a-f]{8,})') {
    $kind = 'Gist'; $g = & $api "gists/$($Matches[2])"; $title = "$($g.owner.login) (Gist)"; & $addGist $g
  }
  elseif ($u -match '^https?://gist\.github\.com/([^/]+)$') {
    $kind = 'Gist-Sammlung'; $title = "$($Matches[1]) (Gists)"
    foreach ($g in @(& $api "users/$($Matches[1])/gists?per_page=100")) { & $addGist $g }
  }
  elseif ($u -match '^https?://github\.com/topics/([\w.-]+)') {
    $topic = $Matches[1].ToLowerInvariant(); $kind = 'Themenseite'; $title = $topic; $u = "https://github.com/topics/$topic"
    $repos = [Collections.Generic.List[object]]::new()
    for ($page = 1; $page -le 3; $page++) {
      $found = @((& $api "search/repositories?q=topic:$topic&sort=stars&per_page=100&page=$page").items)
      $repos.AddRange([object[]]$found); if ($found.Count -lt 100) { break }
    }
    $trees = @{}
    $repos | ForEach-Object -ThrottleLimit 8 -Parallel {
      $p = "repos/$($_.full_name)/git/trees/$([Uri]::EscapeDataString($_.default_branch))?recursive=1"
      $t = $null
      if ($using:hasGh) { $j = gh api $p 2>$null; if ($LASTEXITCODE -eq 0) { $t = $j | ConvertFrom-Json } }
      if ($null -eq $t) { try { $t = Invoke-RestMethod "https://api.github.com/$p" -Headers $using:ApiHeaders -TimeoutSec 30 } catch {} }
      @{ Name = $_.full_name; Tree = $t }
    } | ForEach-Object { if ($_.Tree) { $trees[$_.Name] = $_.Tree } }
    $skipped = $repos.Count - $trees.Count
    if ($repos.Count -and -not $trees.Count) { throw (L '403: GitHub erlaubt gerade keine Abfragen.' '403: GitHub allows no requests right now.') }
    # Unveraenderte Kopien der offiziellen Themes ausblenden, die kommen ueber ihre eigene Quelle
    $shas = [Collections.Generic.HashSet[string]]::new()
    try { foreach ($f in (& $api 'repos/JanDeDobbeleer/oh-my-posh/git/trees/main?recursive=1').tree) { if ($f.path -match "^themes/.+$ThemePattern") { [void]$shas.Add($f.sha) } } } catch {}
    # Nach Sternen: von mehrfach vorhandenen Dateien bleibt die aus dem bekanntesten Projekt
    foreach ($x in $repos) { if ($trees.ContainsKey($x.full_name)) { & $addRepo $x.owner.login $x.name $x.default_branch $null $trees[$x.full_name] $shas } }
  }
  elseif ($u -match '^https?://github\.com/([^/]+)/([^/]+?)(?:\.git)?(?:/tree/([^/]+)(?:/(.+))?)?$') {
    $o = $Matches[1]; $r = $Matches[2]; $b = $Matches[3]; $s = $Matches[4]
    $kind = if ($s) { 'Repo-Ordner' } else { 'GitHub-Repo' }
    $title = "$r ($o)"; & $addRepo $o $r $b $s
  }
  elseif ($u -match '^https?://github\.com/([^/]+)/([^/]+)/discussions(?:/categories/([^/?]+))?') {
    $o = $Matches[1]; $r = $Matches[2]; $slug = if ($Matches[3]) { $Matches[3] } else { 'themes' }
    $kind = 'Diskussionen'; $title = "Diskussionen ($r)"; $gists = @{}; $repos = @{}
    foreach ($post in @(Get-DiscussionPosts $o $r $slug)) {
      $body = [string]$post.Body; $before = $items.Count + $gists.Count
      # 1. Links auf Dateien (das Hauptrepo selbst ist eine eigene Quelle)
      foreach ($m in [regex]::Matches($body, 'https?://[^\s"''<>()\[\]]+?\.omp\.(?:json|ya?ml|toml)')) {
        $l = $m.Value -replace '^https://github\.com/([^/]+)/([^/]+)/(?:blob|raw)/', 'https://raw.githubusercontent.com/$1/$2/' -replace '/refs/heads/', '/'
        if ($l -match "githubusercontent\.com/$o/$r/" -or $l -notmatch 'githubusercontent\.com|gitlab|codeberg') { continue }
        $items.Add((New-ThemeItem ([Uri]::UnescapeDataString(($l -split '/')[-1])) $l $post.Author))
      }
      # 2. Gists
      foreach ($m in [regex]::Matches($body, 'gist\.github\.com/[\w-]+/([0-9a-f]{20,})')) { $gists[$m.Groups[1].Value] = 1 }
      # 3. Direkt in den Beitrag eingefuegter Theme-Code
      $blocks = @([regex]::Matches($body, '(?s)```[ \t]*\w*[ \t]*\r?\n(.*?)```') | ForEach-Object { $_.Groups[1].Value })
      if (-not $blocks.Count -and $body -match '(?s)(\{.*"blocks"\s*:.*\})') { $blocks = @($Matches[1]) }
      $k = 0
      foreach ($c in $blocks) {
        $ext = if ($c -match '"blocks"\s*:' -and $c -match '"segments"\s*:') { 'json' } elseif ($c -match '(?m)^blocks:' -and $c -match 'segments:') { 'yaml' } elseif ($c -match '(?m)^\s*\[\[blocks\]\]') { 'toml' } else { continue }
        if ($ext -eq 'json') { try { $null = $c | ConvertFrom-Json -ErrorAction Stop } catch { continue } }
        $k++; $nm = ($post.Title -replace '(?i)\b(my|a|the|new|theme|custom)\b', '' -replace '[^\w .-]', ' ' -replace '\s+', ' ').Trim(' ', '-', '.')
        if (-not $nm) { $nm = "$($post.Author)-theme" }; if ($nm.Length -gt 32) { $nm = $nm.Substring(0, 32).Trim() }; if ($k -gt 1) { $nm += " $k" }
        $it = New-ThemeItem $nm "$($post.Url)#theme-$k.omp.$ext" $post.Author
        $tf = [IO.Path]::Combine($ThemeDir, "$($it.Id).omp.$ext"); if (-not [IO.File]::Exists($tf) -or -not (Test-ThemeCommands $c)) { [IO.File]::WriteAllText($tf, $c) }; $items.Add($it)
      }
      # 4. Nur wenn sonst nichts da ist: verlinktes Repo durchsuchen
      if ($items.Count + $gists.Count -eq $before) {
        foreach ($m in [regex]::Matches($body, 'https://github\.com/([\w-]+)/([\w.-]+)')) { if ($m.Groups[1].Value -notin 'user-attachments', $o -and $m.Groups[2].Value -ne $r) { $repos["$($m.Groups[1].Value)/$($m.Groups[2].Value -replace '\.git$')"] = 1 } }
      }
    }
    # Gists und Repos parallel abfragen; Repos mit sehr vielen Themes sind Kopien des Hauptrepos
    $libFile = [IO.Path]::Combine($PSScriptRoot, 'ThemeLib.ps1')
    $links = @($gists.Keys | ForEach-Object { "https://gist.github.com/x/$_" }) + @($repos.Keys | Select-Object -First 25 | ForEach-Object { "https://github.com/$_" })
    foreach ($x in @($links | ForEach-Object -ThrottleLimit 8 -Parallel { . $using:libFile; try { $f = Find-Themes $_; if ($f.Items.Count -le 15) { $f.Items } } catch {} })) { $items.Add($x) }
  }
  elseif ($u -match '^https?://github\.com/([^/]+)$') {
    $o = $Matches[1]; $kind = 'GitHub-Profil'; $title = $o
    $repos = @(& $api "users/$o/repos?per_page=100&sort=pushed" | Where-Object { "$($_.name) $($_.description)" -match 'posh|dotfile|theme|prompt|terminal|shell' } | Select-Object -First 12)
    foreach ($r in $repos) { try { & $addRepo $o $r.name $r.default_branch $null } catch {} }
    foreach ($g in @(& $api "users/$o/gists?per_page=100")) { & $addGist $g }
  }
  else {
    $kind = 'Webseite'; $title = ([Uri]$u).Host
    $html = (Invoke-WebRequest $u -TimeoutSec 30).Content
    foreach ($m in [regex]::Matches($html, '(?:href|src)\s*=\s*["'']([^"''<>\s]+\.omp\.(?:json|ya?ml|toml))')) {
      $abs = [Uri]::new([Uri]$u, $m.Groups[1].Value).AbsoluteUri -replace '^https://github\.com/([^/]+)/([^/]+)/(?:blob|raw)/', 'https://raw.githubusercontent.com/$1/$2/'
      $items.Add((New-ThemeItem ([Uri]::UnescapeDataString(($abs -split '/')[-1])) $abs ([Uri]$abs).Host))
    }
  }
  $seen = @{}
  $order = if ($kind -eq 'Themenseite') { 'Author', 'Name' } else { 'Name' }
  $unique = @($items | Where-Object { if ($seen[$_.Id]) { $false } else { $seen[$_.Id] = $true; $true } } | Sort-Object $order)
  [pscustomobject]@{ Id = (Get-TextHash $u); Title = $title; Kind = $kind; Url = $u; Items = $unique; Skipped = $skipped }
}

# Verstaendlicher Text fuer Netzwerkfehler
function Get-WebErrorText([string]$Message) {
  if ($Message -match '\b(404|410)\b') { L 'Unter dieser Adresse gibt es nichts (mehr), oder sie ist nicht öffentlich.' 'There is nothing at this address (any more), or it is not public.' }
  elseif ($Message -match '\b(403|429)\b') { L 'GitHub erlaubt gerade keine weiteren Abfragen. Versuche es in einer Stunde noch einmal.' 'GitHub allows no more requests right now. Try again in an hour.' }
  else { L "Nicht erreichbar: $Message" "Not reachable: $Message" }
}

# Fragt Theme-Links einzeln ab, ohne sie herunterzuladen. Liefert je Theme: ok, weg oder unklar.
# Nur 404 und 410 gelten als "weg", alles andere kann eine voruebergehende Stoerung sein.
function Test-ThemeLinks([object[]]$Items) {
  $Items | ForEach-Object -ThrottleLimit 8 -Parallel {
    $s = 'unklar'
    try {
      if ($_.Url -match '^https?://') {
        $c = [int](Invoke-WebRequest ($_.Url -replace '#.*$') -Method Head -TimeoutSec 15 -SkipHttpErrorCheck -Headers @{ 'User-Agent' = 'posh-theme-manager' }).StatusCode
        $s = if ($c -in 404, 410) { 'weg' } elseif ($c -lt 400) { 'ok' } else { 'unklar' }
      } else { $s = if ([IO.File]::Exists(($_.Url -replace '^mitgeliefert/', "$using:OwnDir\"))) { 'ok' } else { 'weg' } }
    } catch {}
    [pscustomobject]@{ Id = $_.Id; Name = $_.Name; State = $s }
  }
}

# Prueft eine Quelle, ohne etwas zu uebernehmen oder zu entfernen.
#   $Known  = Themes, die aus dieser Quelle uebernommen sind (Id, Name, Url)
#   $AllIds = Ids aller vorhandenen Themes, um unbekannte zu zaehlen
function Test-Source($Source, [object[]]$Known, [string[]]$AllIds) {
  $res = @{ Id = $Source.Id; State = 'ok'; Text = ''; New = 0; Gone = @(); GoneIds = @(); Unsure = 0 }
  $Known = @($Known | Where-Object { $_ }); $check = $Known; $extra = ''
  if ($Source.Url -and $Source.Kind -ne 'Einzelnes Theme') {
    try { $f = Find-Themes $Source.Url } catch { $res.State = 'fehler'; $res.Text = Get-WebErrorText $_.Exception.Message; return $res }
    if (-not $f.Items.Count) { $res.State = 'warnung'; $res.Text = L 'Erreichbar, aber dort sind keine Themes mehr zu finden.' 'Reachable, but there are no themes there any more.'; return $res }
    $ids = @($f.Items.Id); $res.New = @($ids | Where-Object { $_ -notin $AllIds }).Count
    # Was in der Liste fehlt, wird einzeln nachgeprueft: es kann trotzdem noch da sein.
    # Diskussionen und Webseiten nennen nur Links, dort kann auch ein gelisteter Link tot sein.
    if ($Source.Kind -notin 'Diskussionen', 'Webseite') { $check = @($Known | Where-Object { $_.Id -notin $ids }) }
    if ($res.New) { $extra = if ($res.New -eq 1) { L ' 1 weiteres ist dort und noch nicht übernommen.' ' 1 more is there and not added yet.' } else { L " $($res.New) weitere sind dort und noch nicht übernommen." " $($res.New) more are there and not added yet." } }
  }
  $links = @(if ($check.Count) { Test-ThemeLinks $check })
  $res.Gone = @($links | Where-Object State -eq 'weg' | ForEach-Object Name | Sort-Object); $res.Unsure = @($links | Where-Object State -eq 'unklar').Count
  $res.GoneIds = @($links | Where-Object State -eq 'weg' | ForEach-Object Id)
  $n = $Known.Count; $g = $res.Gone.Count
  if ($g) {
    $names = ($res.Gone | Select-Object -First 3) -join ', '; if ($g -gt 3) { $names += L " und $($g - 3) weitere" " and $($g - 3) more" }
    $res.State = if ($g -eq $n) { 'fehler' } else { 'warnung' }
    $res.Text = if ($n -eq 1) { L 'Das Theme gibt es dort nicht mehr.' 'The theme is no longer there.' } else { L "$g von $n Themes gibt es dort nicht mehr: $names." "$g of $n themes are no longer there: $names." }
  } elseif ($res.Unsure -and $res.Unsure -eq $n) { $res.State = 'fehler'; $res.Text = L 'Gerade nicht erreichbar.' 'Not reachable right now.' }
  elseif ($res.Unsure) { $res.State = 'warnung'; $res.Text = L "$($res.Unsure) von $n Links ließen sich gerade nicht prüfen." "$($res.Unsure) of $n links could not be checked right now." }
  else { $res.Text = if ($n -eq 0) { L 'Erreichbar.' 'Reachable.' } elseif ($n -eq 1) { L 'Erreichbar, das Theme ist noch da.' 'Reachable, the theme is still there.' } else { L "Erreichbar, alle $n Themes sind noch da." "Reachable, all $n themes are still there." } }
  $res.Text += $extra
  $res
}

# Vorlagen ({{ ... }}) koennen auch ohne Befehls-Segment Programme starten ("cmd"), Dateien lesen oder Namen aufloesen
$TemplateRisk = '(?<![.\w$"''/-])(cmd|readFile|getHostByName)(?=\s*[(|)]|\s+["`$.(]|\s*-?\}\})'
# Eine Adresse mit Platzhaltern kann Angaben vom Rechner mitschicken (Wakatime braucht das fuer den eigenen Schluessel)
$UrlRisk = '(?<![.\w$])url["'']?[ \t]*[:=][ \t]*(["'']?(?!https://wakatime\.com/)[^"''\r\n]*\{\{|[>|])'

# Verschleierte Schreibweisen aufloesen ("comm\u0061nd", \" in JSON), sonst liefe so etwas ungefragt
function Expand-ThemeText([string]$Text) {
  $t = [regex]::Replace($Text, '\\(?:u00|x|U000000)([0-7][0-9a-fA-F])', { param($x) [string][char][Convert]::ToInt32($x.Groups[1].Value, 16) }) -replace '\\\r?\n\s*', ''
  [regex]::Replace($t, '\\([\\"''/nrt])', { param($x) if ($x.Groups[1].Value -in 'n', 'r', 't') { ' ' } else { $x.Groups[1].Value } })
}
# Nennt ein Segment vom Typ "command" ueberhaupt etwas zum Ausfuehren? Manche Themes nutzen den Typ nur
# als Huelle (etwa fuer Tipp-Texte). Nur bei sauberem JSON laesst sich das sicher sagen, sonst gilt: ja.
function Test-CommandFilled([string]$Text) {
  try { $json = $Text | ConvertFrom-Json -ErrorAction Stop } catch { return $true }
  if ($json -isnot [Management.Automation.PSCustomObject]) { return $true }
  $walk = [Collections.Generic.Stack[object]]::new(); $walk.Push($json)
  while ($walk.Count) {
    $o = $walk.Pop()
    if ($o -is [Array]) { foreach ($x in $o) { if ($null -ne $x) { $walk.Push($x) } }; continue }
    if ($o -isnot [Management.Automation.PSCustomObject]) { continue }
    if ($o.type -eq 'command') { foreach ($s in $o, $o.properties, $o.options) { if ($s.command -or $s.script -or $s.shell -or $s.args) { return $true } } }
    foreach ($p in $o.PSObject.Properties) { if ($null -ne $p.Value) { $walk.Push($p.Value) } }
  }
  $false
}
# Bringt ein Theme eigene Befehle mit (Segment "command" oder Aufruf in einer Vorlage), schickt es Daten weg
# oder laedt es andere Configs nach ("extends")?
function Test-ThemeCommands([string]$Text) {
  $t = Expand-ThemeText $Text
  # Der zweite "type"-Ausdruck: YAML-Umwege wie "type: !!str command" oder "type: *verweis" gelten vorsichtshalber als Befehl
  $segment = $t -match '\btype["'']*\s*[:=]\s*["'']*command\b' -or $t -match '\btype["'']?[ \t]*:[ \t]*[*!&>|]'
  ($segment -and (Test-CommandFilled $Text)) -or
  $t -match '(?m)(^|[{,])\s*["'']?extends["'']?\s*[:=](?![ \t]*(""|'''')[ \t]*([,}\r]|$))' -or
  $t -cmatch $TemplateRisk -or $t -match $UrlRisk
}
# Was ein Theme ausfuehren, nachladen oder verschicken wuerde, lesbar fuer die Rueckfrage
function Get-ThemeCommandText([string]$Text) {
  $list = [Collections.Generic.List[string]]::new()
  try {
    $walk = [Collections.Generic.Stack[object]]::new(); $walk.Push(($Text | ConvertFrom-Json -ErrorAction Stop))
    while ($walk.Count) {
      $o = $walk.Pop()
      if ($o -is [string]) { if ($o -cmatch $TemplateRisk) { $list.Add($o.Trim()) }; continue }   # die ganze Vorlage, nicht nur ein Ausschnitt
      if ($o -is [Array]) { foreach ($x in $o) { if ($null -ne $x) { $walk.Push($x) } }; continue }
      if ($o -isnot [Management.Automation.PSCustomObject]) { continue }
      if ($o.extends) { $list.Add("extends: $($o.extends)") }
      if ("$($o.url)".Contains('{{') -and "$($o.url)" -notmatch '^https://wakatime\.com/') { $list.Add("url: $($o.url)") }
      if ($o.type -eq 'command') {
        $found = $false
        foreach ($s in $o, $o.properties, $o.options) { if ($s.command -or $s.script) { $found = $true; $list.Add((@(@($s.shell, $s.command) + @($s.args) + @($s.script) | Where-Object { $_ }) -join ' ')) } }
        # Nur der Typ allein sagt nichts: dann das ganze Segment zeigen
        if (-not $found) { $list.Add((L 'Ein Segment vom Typ "command", aber ohne Befehl und ohne Skript. Das steht darin:' 'A segment of type "command", but with no command and no script. This is what it contains:') + "`n" + ($o | ConvertTo-Json -Depth 5)) }
      }
      foreach ($p in $o.PSObject.Properties) { if ($p.Value -is [string] -or $p.Value -is [Array] -or $p.Value -is [Management.Automation.PSCustomObject]) { $walk.Push($p.Value) } }
    }
  } catch {}
  # YAML, TOML oder unbekannter Aufbau: die betreffenden Zeilen zeigen, mehrzeilige Skripte vollstaendig
  if (-not $list.Count) {
    # Am Original zerlegen: Expand-ThemeText wuerde Zeilen verbinden und \n in Skripten aufloesen
    $lines = $Text -split '\r?\n'
    for ($i = 0; $i -lt $lines.Count; $i++) {
      $x = Expand-ThemeText $lines[$i]
      $isKey = $x -match '\b(command|script|shell|args|extends)\b["'']?\s*[:=]' -or $x -match '\btype["'']?\s*[:=]\s*(["'']*command\b|[*!&])'
      # Beginnt hier ein mehrzeiliger Wert? YAML: "key: |" oder "key: >", TOML: drei Anfuehrungszeichen
      $block = @()
      if ($x -match '[:=]\s*("""|'''''')' -and ($x.Length - $x.Replace($Matches[1], '').Length) -eq 3) {
        $quote = $Matches[1]
        $block = @(for ($j = $i + 1; $j -lt $lines.Count; $j++) { $lines[$j]; if ($lines[$j].Contains($quote)) { break } })
      } elseif ($x -match '^(\s*(?:-\s+)?)[\w"''.-]+\s*:\s*(.*)$') {
        $indent = $Matches[1].Length; $val = $Matches[2]   # sofort merken, das naechste -match ueberschreibt $Matches
        if ($isKey -or $val -match '^(?:!\S+\s+|&\S+\s+)?[|>]') {
          # Alles tiefer Eingerueckte gehoert dazu (Block, Umbruch, Liste); eine Liste darf auch gleich tief stehen
          $block = @(for ($j = $i + 1; $j -lt $lines.Count; $j++) {
              $z = $lines[$j]; $d = $z.Length - $z.TrimStart().Length
              if ($z.Trim() -and $d -le $indent -and -not (-not $val.Trim() -and $d -eq $indent -and $z.TrimStart().StartsWith('- '))) { break }
              $z })
        }
      }
      $body = Expand-ThemeText ($block -join "`n")
      if ($isKey -or $x -cmatch $TemplateRisk -or $x -match $UrlRisk -or $body -cmatch $TemplateRisk) {
        if (-not $block.Count) { $list.Add($x.Trim()); continue }
        $cut = ($block | Where-Object { $_.Trim() } | ForEach-Object { $_.Length - $_.TrimStart().Length } | Measure-Object -Minimum).Minimum
        $list.Add((@($lines[$i].Trim()) + @($block | ForEach-Object { if ($_.Length -gt $cut) { '    ' + $_.Substring($cut) } else { '' } }) -join "`n").TrimEnd())
        $i += $block.Count
      }
    }
    if ($list.Count -and -not @($list -notmatch '^\W*type["'']?\s*[:=]\s*["'']*command["'',\s]*$').Count) { $list.Add((L 'Die Datei nennt nur den Typ "command", aber keinen Befehl und kein Skript.' 'The file only names the type "command", but no command and no script.')) }
    # Umweg, den die Zeilen oben nicht treffen (auch Verweise "script: *a"): lieber die ganze Datei zeigen
    if ((-not $list.Count -and (Test-ThemeCommands $Text)) -or $Text -match '\b(command|script|args)\b["'']?[ \t]*:[ \t]*\*') { $list.Clear(); $list.Add($Text.Trim()) }
  }
  $all = ($list | Select-Object -Unique) -join "`n"
  if ($all.Length -gt 30000) { $all = $all.Substring(0, 30000) + "`n" + (L '… gekürzt, den Rest zeigt die Theme-Datei.' '… cut off, see the theme file for the rest.') }
  $all
}
function Get-ThemeText([string]$Url) {
  $r = Invoke-WebRequest $Url -TimeoutSec 30 -Headers @{ 'User-Agent' = 'posh-theme-manager' }
  $txt = if ($r.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($r.Content) } else { $r.Content }
  if ($txt.TrimStart().StartsWith('<')) { throw (L 'Kein Theme, sondern eine Webseite.' 'Not a theme but a web page.') }
  $txt
}
# Laedt ein Theme neu und verwirft die gespeicherte Vorschau. Die bisherige Fassung bleibt, wenn die neue
# nicht zu holen ist oder eigene Befehle mitbringt: die wuerden sonst ungefragt im Prompt laufen.
#   State: gleich, geaendert, neu, fehlt, befehle
# -KeepPreview: nur die Vorschau geaenderter Themes verwerfen (fuer das taegliche Aktualisieren)
function Update-ThemeFile($Theme, [switch]$KeepPreview) {
  $res = @{ Id = $Theme.Id; State = 'gleich'; Redraw = $true }
  $ext = if ($Theme.Url -match $ThemePattern) { $Matches[1] } else { 'json' }
  $file = [IO.Path]::Combine($ThemeDir, "$($Theme.Id).omp.$ext")
  $old = if ([IO.File]::Exists($file)) { [IO.File]::ReadAllText($file) }
  # Eingefuegter Code aus Diskussionen hat keine eigene Datei im Netz, den holt die Quellensuche
  if ($Theme.Url -match '^https?://' -and $Theme.Url -notmatch '#theme-\d+\.omp\.') {
    try {
      $new = Get-ThemeText $Theme.Url
      if ($new -notmatch 'blocks|extends') { throw 'kein Theme' }
      if (($new -replace "`r`n", "`n") -cne ($old -replace "`r`n", "`n")) {
        if ($null -ne $old -and (Test-ThemeCommands $new)) { $res.State = 'befehle' }
        else { [IO.File]::WriteAllText("$file.tmp", $new); [IO.File]::Move("$file.tmp", $file, $true); $res.State = if ($null -eq $old) { 'neu' } else { 'geaendert' } }
      }
    } catch { $res.State = 'fehlt' }
  }
  # Themes mit Befehlen behalten ihr Bild: neu zeichnen hiesse, die Befehle auszufuehren
  if ([IO.File]::Exists($file) -and (Test-ThemeCommands ([IO.File]::ReadAllText($file)))) { $res.Redraw = $false }
  elseif (-not $KeepPreview -or $res.State -in 'geaendert', 'neu') { foreach ($n in "$($Theme.Id).svg", "$($Theme.Id).card.png", "$($Theme.Id).card.json") { [IO.File]::Delete([IO.Path]::Combine($PreviewDir, $n)) } }
  $res
}

function Get-ThemeFile($Theme, [switch]$Refresh) {
  $ext = if ($Theme.Url -match $ThemePattern) { $Matches[1] } else { 'json' }
  $file = [IO.Path]::Combine($ThemeDir, "$($Theme.Id).omp.$ext")
  if ($Theme.Url -match '^mitgeliefert/([^/\\]+)$') {
    # Geaenderte Fassung uebernehmen und die alte Vorschau verwerfen
    $txt = [IO.File]::ReadAllText([IO.Path]::Combine($OwnDir, $Matches[1]))
    if (-not [IO.File]::Exists($file) -or [IO.File]::ReadAllText($file) -ne $txt) { [IO.File]::WriteAllText($file, $txt); [IO.File]::Delete([IO.Path]::Combine($PreviewDir, "$($Theme.Id).svg")) }
    return $file
  }
  if ($Refresh -or -not [IO.File]::Exists($file)) {
    [IO.File]::WriteAllText($file, (Get-ThemeText $Theme.Url))
  }
  $file
}

# Laedt ein Theme, liest Eckdaten und rendert die Vorschau (SVG, im Cache).
function Get-ThemeDetails($Theme, [switch]$AllowCommands) {
  $res = @{ Id = $Theme.Id; Ok = $false; Error = ''; File = ''; Svg = ''; Segments = @(); Lines = 1; Style = ''; HasCommand = $false }
  try {
    $res.File = Get-ThemeFile $Theme
    $txt = [IO.File]::ReadAllText($res.File)
    $types = @([regex]::Matches($txt, '(?m)["'']?\btype["'']?\s*[:=]\s*["'']?([a-z_]+)') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -notin 'prompt', 'rprompt', 'text' } | Select-Object -Unique)
    $res.Segments = $types
    $res.Lines = 1 + [regex]::Matches($txt, '["'']?newline["'']?\s*[:=]\s*true').Count
    $res.Style = if ($txt -match '["'']?style["'']?\s*[:=]\s*["'']?(powerline|diamond)') { 'Powerline' } else { 'Minimal' }
    # Themes koennen Befehle enthalten (Segment "command") oder andere Configs nachladen ("extends").
    $res.HasCommand = Test-ThemeCommands $txt
    if ($res.HasCommand -and -not $AllowCommands) { $res.Error = L 'Enthält Befehle – Vorschau erst nach Klick' 'Runs commands – preview only after a click'; return $res }
    $svg = [IO.Path]::Combine($PreviewDir, "$($Theme.Id).svg")
    if (-not [IO.File]::Exists($svg)) {
      $psi = [Diagnostics.ProcessStartInfo]::new('oh-my-posh.exe')
      foreach ($a in 'config', 'export', 'image', '--config', $res.File, '--output', $svg, '--terminal-width', '92') { $psi.ArgumentList.Add($a) }
      $psi.Environment['HOME'] = $psi.Environment['USERPROFILE'] = [IO.Path]::GetDirectoryName($DemoDir); $psi.WorkingDirectory = $DemoDir; $psi.CreateNoWindow = $true; $psi.UseShellExecute = $false
      $psi.Environment['POSH_FCB'] = "Sa 18:30  Bayern – Dortmund"; $psi.Environment['POSH_FCB_MODE'] = 'next'   # Beispiel fuer Themes mit Bayern-Anzeige
      $psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
      $p = [Diagnostics.Process]::Start($psi)
      $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
      if (-not $p.WaitForExit(20000)) { $p.Kill(); throw (L 'Rendern dauerte zu lange.' 'Rendering took too long.') }
      if (-not [IO.File]::Exists($svg)) { throw ((L 'Rendern fehlgeschlagen. ' 'Rendering failed. ') + $e.Result + $o.Result).Trim() }
    }
    $res.Svg = $svg; $res.Ok = $true
  } catch { $res.Error = $_.Exception.Message }
  $res
}

# Fertige Kartenbilder: PNG und Eckdaten je Theme. Damit muss beim naechsten Start kein SVG mehr in
# PowerShell umgesetzt werden. Beim Schwaerzen ($env:POSHNEXT_MASK) nie benutzen, sonst koennte ein
# ungeschwaerztes Bild in einem Screenshot landen.
$CardVersion = 2
function Save-CardImage([string]$Id, $Details, $Pic) {
  if ($env:POSHNEXT_MASK) { return }
  $scale = [Math]::Min(0.78, 84 / $Pic.Height) * 1.5   # anderthalbfach, damit es auch bei 150 % scharf bleibt
  $w = [int][Math]::Ceiling($Pic.Width * $scale); $h = [int][Math]::Ceiling($Pic.Height * $scale)
  $v = [Windows.Media.DrawingVisual]::new(); $dc = $v.RenderOpen(); $dc.DrawImage($Pic.Image, [Windows.Rect]::new(0, 0, $w, $h)); $dc.Close()
  $b = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96, 96, 'Pbgra32'); $b.Render($v)
  $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
  $base = [IO.Path]::Combine($PreviewDir, "$Id.card")
  $f = [IO.File]::Create("$base.png"); try { $e.Save($f) } finally { $f.Dispose() }
  # Die Eckdaten zuletzt: erst sie machen das Bild gueltig
  $meta = @{ V = $CardVersion; W = $Pic.Width; H = $Pic.Height; Colors = @($Pic.Colors); Background = $Pic.Background; Segments = @($Details.Segments); Style = $Details.Style; Lines = $Details.Lines; HasCommand = $Details.HasCommand }
  [IO.File]::WriteAllText("$base.json", ($meta | ConvertTo-Json -Compress))
}
# Liefert das gespeicherte Bild, solange sich das Theme seither nicht geaendert hat
function Get-CachedPreview($Theme) {
  if ($env:POSHNEXT_MASK) { return }
  $base = [IO.Path]::Combine($PreviewDir, "$($Theme.Id).card")
  $ext = if ($Theme.Url -match $ThemePattern) { $Matches[1] } else { 'json' }
  $file = [IO.Path]::Combine($ThemeDir, "$($Theme.Id).omp.$ext")
  if (-not ([IO.File]::Exists("$base.json") -and [IO.File]::Exists("$base.png") -and [IO.File]::Exists($file))) { return }
  $made = [IO.File]::GetLastWriteTimeUtc("$base.json")
  if ([IO.File]::GetLastWriteTimeUtc($file) -gt $made) { return }
  if ($Theme.Url -match '^mitgeliefert/([^/\\]+)$' -and [IO.File]::GetLastWriteTimeUtc([IO.Path]::Combine($OwnDir, $Matches[1])) -gt $made) { return }
  try {
    $meta = [IO.File]::ReadAllText("$base.json") | ConvertFrom-Json
    if ($meta.V -ne $CardVersion) { return }
    $stream = [IO.MemoryStream]::new([IO.File]::ReadAllBytes("$base.png")); $img = [Windows.Media.Imaging.PngBitmapDecoder]::new($stream, 'None', 'OnLoad').Frames[0]; $img.Freeze()
    @{ Meta = $meta; Image = $img; File = $file }
  } catch {}
}

# Wandelt das SVG von oh-my-posh in ein eingefrorenes WPF-Bild (Vektor, scharf in jeder Groesse).
# Der Fensterrahmen des Exports wird weggelassen, den zeichnet die Oberflaeche selbst.
# Ersetzt Benutzer- und Rechnername durch Balken, fuer Bilder zum Veroeffentlichen ($env:POSHNEXT_MASK = 1)
function Hide-Personal([string]$Text) { [regex]::Replace($Text, ([regex]::Escape($env:USERNAME) + '|' + [regex]::Escape($env:COMPUTERNAME)), { param($m) [string]::new([char]0x2588, $m.Length) }, 'IgnoreCase') }

function ConvertFrom-PromptSvg([string]$Path, [string]$FontName = 'FiraCode Nerd Font Mono') {
  $inv = [Globalization.CultureInfo]::InvariantCulture
  $x = [Xml.XmlDocument]::new(); $x.PreserveWhitespace = $true; $x.LoadXml([IO.File]::ReadAllText($Path))
  $num = { param($v, $d = 0) if ($v) { [double]::Parse(($v -replace 'px$', ''), $inv) } else { [double]$d } }
  $brushes = @{}
  $grads = @{}
  foreach ($g in $x.GetElementsByTagName('linearGradient')) {
    $b = [Windows.Media.LinearGradientBrush]::new(); $b.StartPoint = '0,0.5'; $b.EndPoint = '1,0.5'
    foreach ($s in $g.GetElementsByTagName('stop')) {
      $o = $s.GetAttribute('offset'); $off = if ($o.EndsWith('%')) { (& $num $o.TrimEnd('%')) / 100 } else { & $num $o }
      $b.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.ColorConverter]::ConvertFromString($s.GetAttribute('stop-color')), $off))
    }
    $b.Freeze(); $grads[$g.GetAttribute('id')] = $b
  }
  $brush = {
    param($c)
    if (-not $c -or $c -eq 'none') { return $null }
    if ($c -match '^url\(#(.+)\)$') { return $grads[$Matches[1]] }
    if (-not $brushes[$c]) { $n = [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($c)); $n.Freeze(); $brushes[$c] = $n }
    $brushes[$c]
  }
  $fam = [Windows.Media.FontFamily]::new("$FontName, FiraCode Nerd Font, Segoe UI Emoji, Segoe UI Symbol")
  $colors = [ordered]@{}; $bg = '#151515'; $right = 0.0; $bottom = 0.0; $top = [double]::MaxValue
  $dg = [Windows.Media.DrawingGroup]::new(); $dc = $dg.Open()
  foreach ($n in $x.DocumentElement.ChildNodes) {
    if ($n.NodeType -ne 'Element') { continue }
    $cls = $n.GetAttribute('class')
    if ($cls -like 'omp-window*') { if ($cls -eq 'omp-window-content') { $bg = $n.GetAttribute('fill') }; continue }
    $fill = $n.GetAttribute('fill')
    if ($n.LocalName -eq 'rect') {
      $r = [Windows.Rect]::new((& $num $n.GetAttribute('x')), (& $num $n.GetAttribute('y')), (& $num $n.GetAttribute('width')), (& $num $n.GetAttribute('height')))
      $dc.DrawRectangle((& $brush $fill), $null, $r)
      if ($fill -match '^#' -and $r.Width -gt 12) { $colors[$fill] = 1 }
      $right = [Math]::Max($right, $r.Right); $bottom = [Math]::Max($bottom, $r.Bottom); $top = [Math]::Min($top, $r.Top)
    }
    elseif ($n.LocalName -eq 'text') {
      $t = $n.InnerText; if ($env:POSHNEXT_MASK) { $t = Hide-Personal $t }; if (-not $t -or $t -match '^\s*ohmyposh\.dev\s*$') { continue }
      $size = & $num $n.GetAttribute('font-size') 16
      $st = if ($n.GetAttribute('font-style') -eq 'italic') { 'Italic' } else { 'Normal' }
      $wt = if ($n.GetAttribute('font-weight') -match 'bold|[6-9]00') { 'Bold' } else { 'Normal' }
      $face = [Windows.Media.Typeface]::new($fam, $st, $wt, 'Normal')
      $br = & $brush $fill; if (-not $br) { $br = [Windows.Media.Brushes]::White }
      $ft = [Windows.Media.FormattedText]::new($t, $inv, 'LeftToRight', $face, $size, $br, $null, 'Display', 1.0)
      if ($n.GetAttribute('text-decoration') -match 'underline') { $ft.SetTextDecorations([Windows.TextDecorations]::Underline) }
      $tx = & $num $n.GetAttribute('x'); $ty = & $num $n.GetAttribute('y'); $len = & $num $n.GetAttribute('textLength')
      $w = $ft.WidthIncludingTrailingWhitespace
      $sx = if ($len -gt 0 -and $w -gt 0) { $len / $w } else { 1.0 }
      $dc.PushTransform([Windows.Media.MatrixTransform]::new($sx, 0, 0, 1, $tx, $ty - $ft.Baseline))
      $dc.DrawText($ft, [Windows.Point]::new(0, 0)); $dc.Pop()
      if ($t.Trim()) {
        if ($fill -match '^#') { $colors[$fill] = 1 }
        $right = [Math]::Max($right, $tx + [Math]::Max($len, $w)); $bottom = [Math]::Max($bottom, $ty + 5); $top = [Math]::Min($top, $ty - 14)
      }
    }
    elseif ($n.LocalName -eq 'path') { $dc.DrawGeometry((& $brush $fill), $null, [Windows.Media.Geometry]::Parse($n.GetAttribute('d'))) }
    elseif ($n.LocalName -eq 'line') {
      $pen = [Windows.Media.Pen]::new((& $brush $n.GetAttribute('stroke')), (& $num $n.GetAttribute('stroke-width') 1))
      $dc.DrawLine($pen, [Windows.Point]::new((& $num $n.GetAttribute('x1')), (& $num $n.GetAttribute('y1'))), [Windows.Point]::new((& $num $n.GetAttribute('x2')), (& $num $n.GetAttribute('y2'))))
    }
  }
  $dc.Close()
  if ($top -gt 1e6) { $top = 0; $right = 100; $bottom = 40 }
  # Transparente Flaeche als Rahmen: legt die Bildgroesse fest
  $wrap = [Windows.Media.DrawingGroup]::new(); $dc = $wrap.Open()
  $total = & $num $x.DocumentElement.GetAttribute('width')
  $dc.DrawRectangle([Windows.Media.Brushes]::Transparent, $null, [Windows.Rect]::new(16, $top - 2, [Math]::Max($total - 32, $right - 16), $bottom - $top + 4))
  $dc.DrawDrawing($dg); $dc.Close()
  $img = [Windows.Media.DrawingImage]::new($wrap); $img.Freeze()
  @{ Image = $img; Background = $bg; Colors = @($colors.Keys | Select-Object -First 7); Width = $img.Width; Height = $img.Height }
}
