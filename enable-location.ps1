$Dir = 'C:\ProgramData\ACROVE'
if (-not (Test-Path $Dir)) { New-Item -ItemType Directory -Path $Dir | Out-Null }
$Log = Join-Path $Dir 'location_enable.log'
function W($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $env:COMPUTERNAME $m" | Out-File $Log -Append -Encoding utf8 }

try {   
    W "START: Enabling Location Services & Browser Policies"

    # 1. デバイス全体の位置情報アクセス許可 (Allow)
    $ConsentPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location'
    if (-not (Test-Path $ConsentPath)) { New-Item -Path $ConsentPath -Force | Out-Null }
    Set-ItemProperty -Path $ConsentPath -Name 'Value' -Value 'Allow' -Type String -Force

    # 2. Windows 10/11 位置情報サービスの有効化 (0 = 有効 / 1 = 無効)
    $SensorPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'
    if (-not (Test-Path $SensorPath)) { New-Item -Path $SensorPath -Force | Out-Null }
    Set-ItemProperty -Path $SensorPath -Name 'DisableLocation' -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $SensorPath -Name 'DisableWindowsLocationProvider' -Value 0 -Type DWord -Force

    # 3. Geolocation Service (lfsvc) を自動起動にして開始
    Set-Service -Name 'lfsvc' -StartupType Automatic
    Start-Service -Name 'lfsvc' -ErrorAction SilentlyContinue

    # 4. Google Chrome でバクラク勤怠（サブドメイン含む）の位置情報を強制許可
    $ChromeGeoPath = 'HKLM:\SOFTWARE\Policies\Google\Chrome\GeolocationAllowedForUrls'
    if (-not (Test-Path $ChromeGeoPath)) { New-Item -Path $ChromeGeoPath -Force | Out-Null }
    Set-ItemProperty -Path $ChromeGeoPath -Name '1' -Value 'https://[*.]bakuraku.jp' -Type String -Force

    # 5. Microsoft Edge でバクラク勤怠（サブドメイン含む）の位置情報を強制許可
    $EdgeGeoPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\GeolocationAllowedForUrls'
    if (-not (Test-Path $EdgeGeoPath)) { New-Item -Path $EdgeGeoPath -Force | Out-Null }
    Set-ItemProperty -Path $EdgeGeoPath -Name '1' -Value 'https://[*.]bakuraku.jp' -Type String -Force

    $svc = Get-Service -Name 'lfsvc'
    W "SUCCESS: Location & Browser policies enabled. lfsvc status=$($svc.Status)"
    exit 0
}
catch {
    W "ERROR: $($_.Exception.Message)"
    exit 1
}