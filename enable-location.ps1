$ErrorActionPreference = 'Stop'

$Dir = 'C:\ProgramData\ACROVE'
if (-not (Test-Path $Dir)) { New-Item -ItemType Directory -Path $Dir | Out-Null }
$Log = Join-Path $Dir 'location_enable.log'
function W($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $env:COMPUTERNAME $m" | Out-File $Log -Append -Encoding utf8 }

$Step = "Init"
try {   
    W "START: Enabling Location Services & Browser Policies"

    # 1. デバイス全体の位置情報アクセス許可 (Allow)
    $Step = "1.ConsentStore"
    $ConsentPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location'
    w "# 1. デバイス全体の位置情報アクセス許可 (Allow)"
    W $ConsentPath
    if (-not (Test-Path $ConsentPath)) { New-Item -Path $ConsentPath -Force | Out-Null }
    Set-ItemProperty -Path $ConsentPath -Name 'Value' -Value 'Allow' -Type String -Force

    # 2. Windows 10/11 位置情報サービスの有効化 (0 = 有効 / 1 = 無効)
    $Step = "2.LocationAndSensors"
    $SensorPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'
    w "# 2. Windows 10/11 位置情報サービスの有効化 (0 = 有効 / 1 = 無効)"
    w $SensorPath
    if (-not (Test-Path $SensorPath)) { New-Item -Path $SensorPath -Force | Out-Null }
    Set-ItemProperty -Path $SensorPath -Name 'DisableLocation' -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $SensorPath -Name 'DisableWindowsLocationProvider' -Value 0 -Type DWord -Force

    # 3. Geolocation Service (lfsvc) を自動起動にして開始
    $Step = "3.Service_lfsvc"
    w "# 3. Geolocation Service (lfsvc) を自動起動にして開始"
    Set-Service -Name 'lfsvc' -StartupType Automatic
    Start-Service -Name 'lfsvc'

    # 4. Google Chrome でバクラク勤怠（サブドメイン含む）の位置情報を強制許可
    $Step = "4.ChromePolicy"
    $ChromeGeoPath = 'HKLM:\SOFTWARE\Policies\Google\Chrome\GeolocationAllowedForUrls'
    w "# 4. Google Chrome でバクラク勤怠（サブドメイン含む）の位置情報を強制許可"
    w $ChromeGeoPath
    if (-not (Test-Path $ChromeGeoPath)) { New-Item -Path $ChromeGeoPath -Force | Out-Null }
    Set-ItemProperty -Path $ChromeGeoPath -Name '1' -Value 'https://[*.]bakuraku.jp' -Type String -Force

    # 5. Microsoft Edge でバクラク勤怠（サブドメイン含む）の位置情報を強制許可
    $Step = "5.EdgePolicy"
    $EdgeGeoPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\GeolocationAllowedForUrls'
    w "# 5. Microsoft Edge でバクラク勤怠（サブドメイン含む）の位置情報を強制許可"
    w $EdgeGeoPath
    if (-not (Test-Path $EdgeGeoPath)) { New-Item -Path $EdgeGeoPath -Force | Out-Null }
    Set-ItemProperty -Path $EdgeGeoPath -Name '1' -Value 'https://[*.]bakuraku.jp' -Type String -Force

    # 6. 事後検証（値が本当に反映されているかチェック）
    $Step = "6.Verify"
    $vConsent = (Get-ItemProperty -Path $ConsentPath -Name 'Value').Value
    $vDisableLoc = (Get-ItemProperty -Path $SensorPath -Name 'DisableLocation').DisableLocation
    $vChrome = (Get-ItemProperty -Path $ChromeGeoPath -Name '1').'1'
    $vEdge = (Get-ItemProperty -Path $EdgeGeoPath -Name '1').'1'
    $svc = Get-Service -Name 'lfsvc'

    if ($vConsent -ne 'Allow' -or $vDisableLoc -ne 0 -or $vChrome -ne 'https://[*.]bakuraku.jp' -or $vEdge -ne 'https://[*.]bakuraku.jp' -or $svc.Status -ne 'Running') {
        throw "Verification failed: Consent=$vConsent, DisableLoc=$vDisableLoc, Chrome=$vChrome, Edge=$vEdge, lfsvc=$($svc.Status)"
    }

    W "SUCCESS: Verified all settings. lfsvc status=$($svc.Status)"
    exit 0
}
catch {
    W "ERROR at [$Step]: $($_.Exception.Message)"
    exit 1
}