$ErrorActionPreference = 'Stop'
$build = Join-Path $PSScriptRoot '../build'
$gradle = Join-Path $build 'build.gradle'
$manifest = Join-Path $build 'src/main/AndroidManifest.xml'
if (!(Test-Path $gradle)) { throw 'Install the Godot Android build template first.' }
$text = [IO.File]::ReadAllText($gradle)
$line = "apply from: '../updates/updates.gradle'"
if (!$text.Contains($line)) { [IO.File]::WriteAllText($gradle, $text + "`n" + $line + "`n") }
$text = [IO.File]::ReadAllText($manifest)
if (!$text.Contains('org.godotengine.plugin.v2.JellyChuteAppUpdates')) {
    $text = $text.Replace('</application>', '<meta-data android:name="org.godotengine.plugin.v2.JellyChuteAppUpdates" android:value="com.godot.game.JellyChuteAppUpdates" /></application>')
    [IO.File]::WriteAllText($manifest, $text)
}

$text = [IO.File]::ReadAllText($manifest)
if (!$text.Contains('org.godotengine.plugin.v2.JellyChuteAppReview')) {
    $text = $text.Replace('</application>', '<meta-data android:name="org.godotengine.plugin.v2.JellyChuteAppReview" android:value="com.godot.game.JellyChuteAppReview" /></application>')
    [IO.File]::WriteAllText($manifest, $text)
}

$text = [IO.File]::ReadAllText($gradle)
$adsLine = "apply from: '../ads/ads.gradle'"
if (!$text.Contains($adsLine)) { [IO.File]::WriteAllText($gradle, $text + "`n" + $adsLine + "`n") }
$text = [IO.File]::ReadAllText($manifest)
if (!$text.Contains('org.godotengine.plugin.v2.JellyChuteAdMob')) {
    $text = $text.Replace('</application>', '<meta-data android:name="org.godotengine.plugin.v2.JellyChuteAdMob" android:value="com.godot.game.JellyChuteAdMob" /></application>')
}
if (!$text.Contains('com.google.android.gms.ads.APPLICATION_ID')) {
    $text = $text.Replace('</application>', '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="ca-app-pub-3940256099942544~3347511713" /></application>')
}
[IO.File]::WriteAllText($manifest, $text)

# All players receive child-directed advertising treatment. Strip identifiers
# and advertising-services permissions added transitively by the ads SDK.
[xml]$privacyManifest = [IO.File]::ReadAllText($manifest)
$androidNamespace = 'http://schemas.android.com/apk/res/android'
$toolsNamespace = 'http://schemas.android.com/tools'
$namespaces = [Xml.XmlNamespaceManager]::new($privacyManifest.NameTable)
$namespaces.AddNamespace('android', $androidNamespace)
foreach ($permissionName in @(
    'com.google.android.gms.permission.AD_ID',
    'android.permission.ACCESS_ADSERVICES_AD_ID',
    'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
    'android.permission.ACCESS_ADSERVICES_TOPICS'
)) {
    $permission = $privacyManifest.SelectSingleNode("/manifest/uses-permission[@android:name='$permissionName']", $namespaces)
    if ($null -eq $permission) {
        $permission = $privacyManifest.CreateElement('uses-permission')
        $null = $permission.SetAttribute('name', $androidNamespace, $permissionName)
        $null = $privacyManifest.DocumentElement.AppendChild($permission)
    }
    $null = $permission.SetAttribute('node', $toolsNamespace, 'remove')
}
$metadataName = 'com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT'
$metadata = $privacyManifest.SelectSingleNode("/manifest/application/meta-data[@android:name='$metadataName']", $namespaces)
if ($null -eq $metadata) {
    $metadata = $privacyManifest.CreateElement('meta-data')
    $null = $metadata.SetAttribute('name', $androidNamespace, $metadataName)
    $null = $privacyManifest.manifest.application.AppendChild($metadata)
}
$null = $metadata.SetAttribute('value', $androidNamespace, 'true')
$privacyManifest.Save($manifest)
