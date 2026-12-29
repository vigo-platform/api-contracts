param([string]$BaseUrl='https://api.vigoapp.ir',[Parameter(Mandatory=$true)][string]$From,[Parameter(Mandatory=$true)][string]$To,[Parameter(Mandatory=$true)][securestring]$AccessToken)
$ErrorActionPreference='Stop'
$ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($AccessToken)
try {$headers=@{Authorization='Bearer '+[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)}} finally {[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)}
$endpoint=$BaseUrl.TrimEnd('/')+'/api/v1/coaches/me/finance/payments'
$range='from='+[uri]::EscapeDataString($From)+'&to='+[uri]::EscapeDataString($To)
$results=New-Object 'System.Collections.Generic.List[object]'
function Check($name,[bool]$ok){$results.Add([pscustomobject]@{Test=$name;Pass=$ok})}
function Report($query){(Invoke-RestMethod -Uri "${endpoint}?$range&$query" -Headers $headers).data}
function SumField($rows,$field){$sum=[bigint]0;foreach($row in $rows){$sum += [bigint]::Parse([string]$row.$field)};return $sum}
$fields=@('totalReceivedAmount','manualGrossAmount','manualReversedAmount','manualNetAmount','vigoRealAmount','vigoTestAmount','vigoUnknownAmount','count')
foreach($source in @('ALL','MANUAL','VIGO')){foreach($g in @('DAY','WEEK','MONTH')){
$r=Report "source=$source&granularity=$g&size=100&athleteSize=100"; $s=$r.summary
Check "$source/$g net" (([bigint]$s.manualGrossAmount-[bigint]$s.manualReversedAmount) -eq [bigint]$s.manualNetAmount)
Check "$source/$g received" (([bigint]$s.manualNetAmount+[bigint]$s.vigoRealAmount) -eq [bigint]$s.totalReceivedAmount)
Check "$source/$g count" ($s.count -eq $r.payments.totalElements)
foreach($f in $fields){Check "$source/$g series $f" ((SumField $r.series.buckets $f) -eq [bigint]$s.$f);if($r.byAthlete.totalPages -le 1){Check "$source/$g athletes $f" ((SumField $r.byAthlete.items $f) -eq [bigint]$s.$f)}}
$b=@($r.series.buckets);$partition=$b.Count -gt 0
if($partition){$partition=([datetimeoffset]$b[0].start -eq [datetimeoffset]$From) -and ([datetimeoffset]$b[-1].end -eq [datetimeoffset]$To);for($i=0;$i -lt $b.Count;$i++){if([datetimeoffset]$b[$i].start -ge [datetimeoffset]$b[$i].end){$partition=$false};if($i -gt 0 -and [datetimeoffset]$b[$i].start -ne [datetimeoffset]$b[$i-1].end){$partition=$false}}}
Check "$source/$g bucket partition" $partition
if($source -eq 'MANUAL'){Check "$source/$g source isolation" (([bigint]$s.vigoRealAmount+[bigint]$s.vigoTestAmount+[bigint]$s.vigoUnknownAmount) -eq 0)}
if($source -eq 'VIGO'){Check "$source/$g source isolation" (([bigint]$s.manualGrossAmount+[bigint]$s.manualReversedAmount+[bigint]$s.manualNetAmount) -eq 0)}
}}
foreach($query in @("$range&source=INVALID","$range&granularity=INVALID","$range&size=101",'source=ALL','from=2026-12-31T00:00:00Z&to=2026-12-01T00:00:00Z','from=2024-01-01T00:00:00Z&to=2026-12-31T00:00:00Z')){ $status=200;try{$null=Invoke-RestMethod -Uri "${endpoint}?$query" -Headers $headers}catch{if($_.Exception.Response){$status=[int]$_.Exception.Response.StatusCode}else{throw}};Check "Invalid query: $query" ($status -eq 400)}
$status=200;try{$null=Invoke-RestMethod -Uri "${endpoint}?$range"}catch{if($_.Exception.Response){$status=[int]$_.Exception.Response.StatusCode}else{throw}};Check 'Anonymous rejected' ($status -eq 401)
$results | Format-Table -AutoSize
$failed=@($results | Where-Object {-not $_.Pass}).Count
Write-Host "Checks: $($results.Count); failures: $failed"
if($failed){exit 1}
