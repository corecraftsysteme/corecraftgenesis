Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = (Get-Location).Path
$BlogRoot = Join-Path $ProjectRoot "blog"

if (-not (Test-Path -LiteralPath $BlogRoot -PathType Container)) {
    throw "Blog-Verzeichnis nicht gefunden: $BlogRoot"
}

$Articles = @(
    @{ No="001"; Dir="tech01-mainchain-audio-core-engine"; Title="Mainchain Audio Core Engine"; Category="ENGINEERING"; Summary="Der modulare DSP-Kern fuer deterministische Mainchain-Sessions, samplegenaue Verarbeitung und reproduzierbare Audiosignalwege." },
    @{ No="002"; Dir="tech02-chain2025-qbft-genesis-mainchain"; Title="Chain2025: QBFT Genesis & Mainchain"; Category="BLOCKCHAIN"; Summary="Genesis-Konfiguration, vier Validatoren und die deterministische Grundlage einer privaten QBFT-Mainchain." },

    @{ No="003"; Dir="tech03-deterministic-io-layer"; Title="Deterministic IO Layer"; Category="P0"; Summary="Definierte Ein- und Ausgabepfade als stabile Grenze zwischen externen Signalen und der EngineCore Runtime." },
    @{ No="004"; Dir="tech04-dsp-framecore"; Title="DSP FrameCore"; Category="P1"; Summary="Framebasierte Signalverarbeitung, kontrollierte Ausfuehrung und reproduzierbare DSP-Zustaende." },
    @{ No="005"; Dir="tech05-routing-layer"; Title="Routing Layer"; Category="P2"; Summary="Deterministische Signalpfade, Modulverbindungen und kontrolliertes Routing innerhalb der Audio Engine." },
    @{ No="006"; Dir="tech06-mainchain-engine"; Title="Mainchain Engine"; Category="P3"; Summary="Die zentrale Ausfuehrungsebene fuer DSP-Module, Signalfluss und Mainchain-Sessions." },
    @{ No="007"; Dir="tech07-audit-layer"; Title="Audit Layer"; Category="P4"; Summary="Nachvollziehbare Pruefpfade, technische Ereignisse und reproduzierbare Audit-Zustaende." },
    @{ No="008"; Dir="tech08-audio-state-snapshots"; Title="Audio State Snapshots"; Category="P5"; Summary="Definierte Momentaufnahmen fuer Wiederherstellung, Vergleich und technische Validierung." },
    @{ No="009"; Dir="tech09-governance-layer"; Title="Governance Layer"; Category="P6"; Summary="Regeln, Freigaben und kontrollierte Aenderungen innerhalb der EngineCore Architektur." },
    @{ No="010"; Dir="tech10-audio-state-recovery"; Title="Audio State Recovery"; Category="P7"; Summary="Wiederherstellung konsistenter Audiozustaende nach Fehlern oder kontrollierten Neustarts." },
    @{ No="011"; Dir="tech11-audio-state-governance"; Title="Audio State Governance"; Category="P8"; Summary="Richtlinien und Regeln fuer Verwaltung, Freigabe und Aenderung von Audiozustaenden." },
    @{ No="012"; Dir="tech12-audio-state-distribution"; Title="Audio State Distribution"; Category="P9"; Summary="Kontrollierte Verteilung definierter Audiozustaende ueber mehrere technische Einheiten." },
    @{ No="013"; Dir="tech13-audio-state-exchange"; Title="Audio State Exchange"; Category="P10"; Summary="Strukturierter Austausch von Zustandsdaten zwischen kompatiblen EngineCore Komponenten." },
    @{ No="014"; Dir="tech14-audio-state-transport-a"; Title="Audio State Transport A"; Category="P11"; Summary="Primaerer Transportpfad fuer stabile und nachvollziehbare Audiozustandsuebertragung." },
    @{ No="015"; Dir="tech15-audio-state-transport-b"; Title="Audio State Transport B"; Category="P12"; Summary="Ergaenzender Transportpfad fuer Redundanz, Trennung und kontrollierte Zustandsuebertragung." },
    @{ No="016"; Dir="tech16-audio-state-monitoring"; Title="Audio State Monitoring"; Category="P13"; Summary="Laufende Beobachtung relevanter Zustaende, Signale und technischer Abweichungen." },
    @{ No="017"; Dir="tech17-audio-state-analytics"; Title="Audio State Analytics"; Category="P14"; Summary="Technische Analyse von Zustandsdaten, Laufzeitmustern und reproduzierbaren Messwerten." },
    @{ No="018"; Dir="tech18-audio-state-archiving"; Title="Audio State Archiving"; Category="P15"; Summary="Langfristige strukturierte Ablage pruefbarer Audio- und Systemzustaende." },
    @{ No="019"; Dir="tech19-audio-state-security"; Title="Audio State Security"; Category="P16"; Summary="Schutz von Zustandsdaten, Zugriffspfaden und sicherheitsrelevanten EngineCore Komponenten." },
    @{ No="020"; Dir="tech20-audio-state-compliance"; Title="Audio State Compliance"; Category="P17"; Summary="Pruefbare Regeln und dokumentierte Kontrollen fuer technische und organisatorische Vorgaben." },
    @{ No="021"; Dir="tech21-audio-state-orchestration"; Title="Audio State Orchestration"; Category="P18"; Summary="Koordination verteilter Prozesse, Module und Zustandswechsel innerhalb der Runtime." },
    @{ No="022"; Dir="tech22-audio-state-scaling"; Title="Audio State Scaling"; Category="P19"; Summary="Kontrollierte Erweiterung von Verarbeitung, Instanzen und verteilten Audioressourcen." },
    @{ No="023"; Dir="tech23-audio-state-failover"; Title="Audio State Failover"; Category="P20"; Summary="Definierte Umschaltung auf Ersatzpfade bei Ausfaellen kritischer Komponenten." },
    @{ No="024"; Dir="tech24-audio-state-diagnostics"; Title="Audio State Diagnostics"; Category="P21"; Summary="Systematische Fehlererkennung, Zustandsanalyse und technische Diagnoseinformationen." },
    @{ No="025"; Dir="tech25-audio-state-simulation"; Title="Audio State Simulation"; Category="P22"; Summary="Reproduzierbare Testszenarien fuer Zustaende, Fehlerfaelle und geplante Systemaenderungen." },
    @{ No="026"; Dir="tech26-audio-state-benchmarking"; Title="Audio State Benchmarking"; Category="P23"; Summary="Vergleichbare Messungen fuer Laufzeit, Stabilitaet und technische Belastbarkeit." },
    @{ No="027"; Dir="tech27-audio-state-tooling"; Title="Audio State Tooling"; Category="P24"; Summary="Werkzeuge fuer Entwicklung, Validierung, Diagnose und kontrollierte Betriebsablaeufe." },
    @{ No="028"; Dir="tech28-audio-state-portal"; Title="Audio State Portal"; Category="P25"; Summary="Zentraler Zugang zu Statusinformationen, Dokumentation und technischen Ressourcen." },
    @{ No="029"; Dir="tech29-cluster-layer"; Title="Cluster Layer"; Category="P26"; Summary="Koordination mehrerer EngineCore Instanzen fuer Verteilung, Redundanz und Skalierung." }
)

$Template = @"
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <title>TECH-{{NO}} - {{TITLE}} | CoreCraft Genesis</title>

    <meta
        name="description"
        content="{{SUMMARY}}"
    >

    <link
        rel="canonical"
        href="https://corecraftgenesis.ch/blog/{{DIR}}/"
    >

    <style>
        :root {
            --bg: #05070a;
            --surface: #0a0f16;
            --text: #f4f7fb;
            --muted: #95a2b3;
            --blue: #4ea1ff;
            --green: #57d38c;
            --line: #1d2a38;
            --max-width: 900px;
        }

        * {
            box-sizing: border-box;
        }

        html {
            scroll-behavior: smooth;
        }

        body {
            margin: 0;
            overflow-x: hidden;
            font-family:
                Inter,
                system-ui,
                -apple-system,
                BlinkMacSystemFont,
                "Segoe UI",
                sans-serif;
            background: var(--bg);
            color: var(--text);
            line-height: 1.75;
        }

        .container {
            width: min(90%, var(--max-width));
            margin: 0 auto;
        }

        header {
            border-bottom: 1px solid var(--line);
        }

        .header-row {
            min-height: 72px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 24px;
        }

        .brand {
            color: var(--text);
            text-decoration: none;
            font-weight: 750;
        }

        .brand span,
        .label {
            color: var(--blue);
        }

        .nav-links {
            display: flex;
            flex-wrap: wrap;
            gap: 18px;
        }

        .nav-links a {
            color: var(--muted);
            text-decoration: none;
        }

        .nav-links a:hover,
        .nav-links a:focus-visible {
            color: var(--text);
        }

        main {
            padding: 100px 0;
        }

        .label {
            text-transform: uppercase;
            letter-spacing: .14em;
            font-size: .8rem;
            font-weight: 750;
        }

        h1 {
            max-width: 850px;
            margin: 20px 0 26px;
            font-size: clamp(2.5rem, 7vw, 5rem);
            line-height: 1.05;
            letter-spacing: -.045em;
            overflow-wrap: anywhere;
        }

        .lead {
            max-width: 760px;
            color: var(--muted);
            font-size: 1.15rem;
        }

        .status {
            max-width: 800px;
            margin-top: 42px;
            padding: 24px;
            border: 1px solid var(--line);
            border-radius: 12px;
            background: var(--surface);
            color: var(--muted);
        }

        .status strong {
            color: var(--green);
        }

        .actions {
            display: flex;
            flex-wrap: wrap;
            gap: 14px;
            margin-top: 34px;
        }

        .button {
            display: inline-block;
            padding: 11px 17px;
            border: 1px solid var(--line);
            border-radius: 8px;
            color: var(--text);
            text-decoration: none;
            font-weight: 700;
        }

        .button-primary {
            border-color: transparent;
            background: var(--blue);
            color: #001326;
        }

        a:focus-visible {
            outline: 3px solid var(--blue);
            outline-offset: 4px;
        }

        footer {
            padding: 36px 0;
            border-top: 1px solid var(--line);
            color: var(--muted);
            font-size: .92rem;
        }

        @media (max-width: 640px) {
            main {
                padding: 68px 0;
            }

            .header-row {
                align-items: flex-start;
                flex-direction: column;
                padding: 18px 0;
            }
        }

        @media (prefers-reduced-motion: reduce) {
            html {
                scroll-behavior: auto;
            }
        }
    </style>
</head>

<body>

<header>
    <div class="container header-row">

        <a class="brand" href="/">
            CoreCraft <span>Genesis</span>
        </a>

        <nav class="nav-links" aria-label="Hauptnavigation">
            <a href="/blog/">Blog</a>
            <a href="/docs/">Dokumentation</a>
            <a href="/products/">Produkte</a>
            <a href="/support/">Support</a>
        </nav>

    </div>
</header>

<main>
    <article class="container">

        <div class="label">
            TECH-{{NO}} · {{CATEGORY}}
        </div>

        <h1>
            {{TITLE}}
        </h1>

        <p class="lead">
            {{SUMMARY}}
        </p>

        <div class="status">
            <strong>Technical Series:</strong>
            Dieser Beitrag ist Bestandteil der fortlaufenden
            CoreCraft Genesis TECH-Serie.
        </div>

        <div class="actions">

            <a
                class="button button-primary"
                href="/blog/"
            >
                Alle Veröffentlichungen
            </a>

            <a
                class="button"
                href="/docs/"
            >
                Dokumentation
            </a>

        </div>

    </article>
</main>

<footer>
    <div class="container">
        © 2026 CoreCraft Genesis
    </div>
</footer>

</body>
</html>
"@

$Created = 0
$Skipped = 0

foreach ($Article in $Articles) {

    $Directory = Join-Path $BlogRoot $Article.Dir
    $Index = Join-Path $Directory "index.html"

    New-Item `
        -ItemType Directory `
        -Path $Directory `
        -Force |
        Out-Null

    if (
        (Test-Path -LiteralPath $Index) -and
        ((Get-Item -LiteralPath $Index).Length -gt 0)
    ) {
        Write-Host `
            "SKIP   $($Article.No)  $Index" `
            -ForegroundColor Yellow

        $Skipped++
        continue
    }

    $Html = $Template

    foreach ($Key in @(
        "NO",
        "DIR",
        "TITLE",
        "CATEGORY",
        "SUMMARY"
    )) {
        $Html = $Html.Replace(
            "{{$Key}}",
            [string]$Article[$Key]
        )
    }

    Set-Content `
        -LiteralPath $Index `
        -Value $Html `
        -Encoding utf8NoBOM

    Write-Host `
        "CREATE $($Article.No)  $Index" `
        -ForegroundColor Green

    $Created++
}

Write-Host "`n=== TECH GENERATOR RESULT ===" -ForegroundColor Cyan
Write-Host "Created : $Created"
Write-Host "Skipped : $Skipped"

$Files = Get-ChildItem `
    -LiteralPath $BlogRoot `
    -Filter "index.html" `
    -File `
    -Recurse |
    Where-Object {
        $_.Directory.Name -like "tech*"
    } |
    Sort-Object FullName

Write-Host "`nGefundene TECH index.html: $($Files.Count)"

$Files |
    Select-Object FullName, Length

$Expected = $Articles.Count

if ($Files.Count -ne $Expected) {
    throw "VALIDIERUNG FEHLGESCHLAGEN: Erwartet $Expected TECH-Dateien, gefunden $($Files.Count)."
}

$EmptyFiles = @(
    $Files |
        Where-Object {
            $_.Length -eq 0
        }
)

if ($EmptyFiles.Count -gt 0) {

    $EmptyFiles |
        Select-Object FullName

    throw "VALIDIERUNG FEHLGESCHLAGEN: Es existieren leere TECH-Dateien."
}

Write-Host "`nVALIDIERUNG: PASS" -ForegroundColor Green
Write-Host "TECH-001 bis TECH-029 sind vorhanden." -ForegroundColor Green
Write-Host "Bestehende befuellte index.html-Dateien wurden nicht ueberschrieben." -ForegroundColor DarkGray
