# Records every word in catalogs.json with Windows' offline Mandarin voice into assets/voice/*.wav.
# usage: powershell -ExecutionPolicy Bypass -File tools\build_voice.ps1    (needs the zh-CN voice and ffmpeg)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$root = Split-Path $PSScriptRoot
$out = Join-Path $root 'assets\voice'
$raw = Join-Path ([IO.Path]::GetTempPath()) 'arena-voice.wav'
$speaker = New-Object System.Speech.Synthesis.SpeechSynthesizer
$speaker.SelectVoice('Microsoft Huihui Desktop')
$speaker.Rate = -2
# Trim the silence at both ends so the word is heard at once, then level the volume.
$trim = 'silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,loudnorm=I=-16:TP=-2,apad=pad_dur=0.05'
foreach ($catalog in (Get-Content (Join-Path $PSScriptRoot 'catalogs.json') -Raw -Encoding UTF8 | ConvertFrom-Json)) {
    foreach ($word in $catalog.words) {
        $speaker.SetOutputToWaveFile($raw)
        $speaker.Speak($word[4])
        $speaker.SetOutputToNull()
        & ffmpeg -v error -y -i $raw -af $trim -ar 32000 -ac 1 -c:a pcm_s16le (Join-Path $out "$($word[0]).wav")
        if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed on $($word[0])" }
    }
}
Remove-Item $raw
"$((Get-ChildItem $out -Filter *.wav).Count) words recorded"
