# Wireshark 4.x 5G NR & 4G LTE Field Profile (`5G-NR-LTE-Field`)

Ready-to-use **Wireshark 4.x configuration profile** (`colorfilters`, `dfilters`, and 1-click toolbar `dfilter_buttons`) plus **two authentic UE-side `.pcapng` (`DLT 252 / exported_pdu`) captures** for 3GPP 5G NR (SA & NSA EN-DC), 4G LTE RRC, 5GS/EPS NAS, and VoLTE/VoNR IMS SIP troubleshooting.

Works out of the box on **standard Wireshark 4.x** (tested on Wireshark `4.6.10`) with **zero custom C plugins or DLLs**, whether your traces come from a rooted Qualcomm Snapdragon phone, `SCAT`, `srsRAN`, `OpenAirInterface`, `Open5GS`, or `free5GC`.

![Wireshark 4.x 5G NR Standalone Registration with 5G-NR-LTE-Field Profile](screenshots/01-wireshark-5g-sa-registration-profile.png)

![Wireshark 4.x 5G NSA EN-DC SCG Addition and NR RRC Reconfiguration](screenshots/02-wireshark-5g-nsa-endc-reconfig-profile.png)

```text
$ tshark -r traces/02_5g_nsa_endc_scg_addition_lte_nr_rrc.pcapng
    1   0.000000     10.0.0.2 -> 10.0.0.1     LTE RRC DL_DCCH 158 RRCConnectionReconfiguration
    2   0.005109     10.0.0.2 -> 10.0.0.1     NR RRC 60 RadioBearerConfig
    3   0.030868     10.0.0.1 -> 10.0.0.2     LTE RRC UL_DCCH 55 MeasurementReport
    4   0.033129     10.0.0.2 -> 10.0.0.1     LTE RRC DL_DCCH 46 UECapabilityEnquiry
    5   0.035011     10.0.0.1 -> 10.0.0.2     LTE RRC UL_DCCH 164 UECapabilityInformation
    6   0.195275     10.0.0.2 -> 10.0.0.1     LTE RRC DL_DCCH 83 RRCConnectionReconfiguration
    7   0.205028     10.0.0.1 -> 10.0.0.2     LTE RRC UL_DCCH 42 RRCConnectionReconfigurationComplete
    8   3.283673     10.0.0.2 -> 10.0.0.1     LTE RRC DL_DCCH 1180 RRCConnectionReconfiguration, RRC Reconfiguration
    9   3.287061     10.0.0.2 -> 10.0.0.1     NR RRC 61 RadioBearerConfig
   10   3.301784     10.0.0.1 -> 10.0.0.2     LTE RRC UL_DCCH 45 RRCConnectionReconfigurationComplete, RRC Reconfiguration Complete
   11   3.368172     10.0.0.1 -> 10.0.0.2     NR RRC 109 Measurement Report
   12   3.368282     10.0.0.1 -> 10.0.0.2     NR RRC 112 Measurement Report
```

---

## 1. Quick Install (Non-Destructive)

The installer creates a dedicated `5G-NR-LTE-Field` folder under your Wireshark `profiles` directory and never touches your `Default` profile.

### Windows (PowerShell)
```powershell
git clone https://github.com/tsebai/wireshark-5g-nr-lte-profile.git
powershell -ExecutionPolicy Bypass -File .\wireshark-5g-nr-lte-profile\install.ps1
```

### Linux & macOS
```bash
git clone https://github.com/tsebai/wireshark-5g-nr-lte-profile.git
bash ./wireshark-5g-nr-lte-profile/install.sh
```

Switch profiles anytime from the **bottom-right corner** of the Wireshark status bar (`Profile: 5G-NR-LTE-Field`), or launch directly from CLI:

```bash
wireshark -C 5G-NR-LTE-Field traces/01_5g_nr_sa_registration_rrc_nas5gs_uecap.pcapng
```

---

## 2. What This Profile Configures

### A. Priority 3GPP Coloring Rules (`colorfilters`)

Rules are ordered top-to-bottom so critical radio failures and handovers are never buried under generic RRC colors:

| Priority | Rule Name | Matched 3GPP Signaling | Visual Cue |
| :--- | :--- | :--- | :--- |
| **1** | `3GPP Failures, Rejects & Causes` | `SCGFailureInformationNR`, `RRCReject`, `RRCReestablishmentRequest`, `5GMM-Cause`, `EMM-Cause`, `SIP >= 400` | Soft red row / dark crimson text |
| **2** | `5G EN-DC SCG & Handover Sync` | `mobilityControlInfo` (4G HO), `reconfigurationWithSync` (5G NR HO / PSCell sync), LTE `RRCConnectionReconfiguration` carrying embedded `nr-rrc` | Warm amber highlight |
| **3** | `UE Capabilities & CA Combos` | `UECapabilityEnquiry` & `UECapabilityInformation` (LTE, NR, MR-DC) | Soft violet highlight |
| **4** | `IMS SIP (VoLTE / VoNR)` | `sip` (`INVITE`, `183 Session Progress`, `PRACK`, `200 OK`, `BYE`) | Rose highlight |
| **5** | `5G NAS (5GMM / 5GSM)` | `nas-5gs` (Registration, Service Request, PDU Session Establishment) | Soft aqua / deep teal |
| **6** | `4G NAS (EPS EMM / ESM)` | `nas-eps` (Attach, TAU, Authentication, Security Mode) | Soft mint / forest green |
| **7** | `Idle Paging & Broadcast MIB/SIB` | Logical channels `PCCH`, `BCCH-BCH`, `BCCH-DL-SCH` (`MIB`, `SIB1..SIB24`, `Paging`) | Muted gray so dedicated UE signaling stands out |
| **8** | `RRC Reconfiguration (NR & LTE)` | Standard bearer / measurement `RRCReconfiguration` & `Complete` | Sky blue |
| **9-11** | `5G NR / 4G LTE / 3G-2G Dedicated` | Remaining `nr-rrc`, `lte_rrc`, `rrc`, `gsm_a.dtap` frames | Clean cyan / indigo / slate |

### B. One-Click Filter Toolbar Buttons (`dfilter_buttons`)

Appears automatically right next to the Wireshark display filter bar:

* **`No Idle/Paging`** : hides all `PCCH` Paging and `BCCH` `MIB`/`SIB` broadcast traffic in one click.
* **`5G NR`** : isolates `nr-rrc || nas-5gs`.
* **`EN-DC / HO`** : jumps straight to 5G NSA `SCG` additions (`nr-SecondaryCellGroupConfig`) and `reconfigurationWithSync` / `mobilityControlInfo` handovers.
* **`NAS`** : isolates `nas-5gs || nas-eps`.
* **`UE Caps`** : isolates `UECapabilityInformation` to inspect declared LTE CA, NR CA, and EN-DC band combinations.
* **`SIP`** : isolates VoLTE / VoNR `IMS SIP`.
* **`Failures`** : surfaces every `SCGFailureInformation`, `RRCReject`, `Reestablishment`, `5GMM/EMM` reject cause, and `SIP 4xx-6xx` response.

> **Wireshark 4.x LTE RRC naming gotcha**: in Wireshark's filter engine, the protocol token uses an underscore (`lte_rrc`, matching the `exported_pdu` dissector table), whereas individual ASN.1 fields use a hyphen (`lte-rrc.rrcConnectionReconfiguration_element`, `lte-rrc.mobilityControlInfo_element`). Every filter in this profile has been validated with `tshark 4.6.10` (`EXIT=0`, zero warnings).

---

## 3. Included Real UE-Side `.pcapng` Captures (`DLT 252`)

Both captures were recorded on a rooted **OnePlus 8T (`KB2003`, Qualcomm Snapdragon 865 + X55 5G)** using `LINKTYPE_WIRESHARK_UPPER_PDU (252)` (`exported_pdu`, direction encoded as `10.0.0.1` = UE Uplink and `10.0.0.2` = Network Downlink) and audited with `tshark -V` to contain zero subscriber PII (`0` IMSI/IMEI/SUCI/GPS):

1. **[`traces/01_5g_nr_sa_registration_rrc_nas5gs_uecap.pcapng`](traces/01_5g_nr_sa_registration_rrc_nas5gs_uecap.pcapng)** (`78` frames, 5G Standalone test lab `PLMN 001-01`):
   * Full 5G SA cell acquisition and NAS registration flow: `MIB` -> `SIB1` -> `RRCSetupRequest` -> `RRCSetup` -> `RRCSetupComplete + 5GS Registration request` -> `SecurityModeCommand/Complete` -> `UECapabilityEnquiry` -> `508-byte NR UECapabilityInformation` -> `NAS-5GS DL/UL Information Transfer` -> `RRCReconfiguration` -> `RRCRelease`.
   * Browser quick-check (no install): [Open a 5G NR RRC / NAS frame in the free Web 3GPP Decoder](https://hicelltek.com/en/5g-nr-rrc-decoder/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark).
2. **[`traces/02_5g_nsa_endc_scg_addition_lte_nr_rrc.pcapng`](traces/02_5g_nsa_endc_scg_addition_lte_nr_rrc.pcapng)** (`12` frames, 4G LTE + 5G NR EN-DC Dual Connectivity):
   * LTE anchor `RRCConnectionReconfiguration` -> `NR RadioBearerConfig` -> `UECapabilityEnquiry / UECapabilityInformation` -> **1,180-byte EN-DC `RRCConnectionReconfiguration` carrying embedded `NR RRCReconfiguration` (`spCellConfig` / `reconfigurationWithSync`)** -> `RRCConnectionReconfigurationComplete + NR RRCReconfigurationComplete` -> live `5G NR MeasurementReport` frames.
   * Browser quick-check (no install): [Open an LTE EN-DC RRCReconfiguration frame in the free Web 3GPP Decoder](https://hicelltek.com/en/lte-rrc-decoder/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark).

---

## 4. Field Capture Tooling & Localized Documentation

These `.pcapng` traces were exported directly from **HiCellTek Monitor** ([Google Play](https://play.google.com/store/apps/details?id=com.hicelltek.monitor&referrer=utm_source%3Dgithub%26utm_medium%3Drepo%26utm_campaign%3Dgithub_wireshark), 15 cumulative minutes free every 24h on compatible rooted 64-bit Qualcomm Snapdragon devices) and can also be inspected frame-by-frame in the free browser-based **[3GPP RRC & NAS ASN.1 Decoder](https://hicelltek.com/en/decoder/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)** ([日本語](https://hicelltek.com/ja/decoder/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [한국어](https://hicelltek.com/ko/decoder/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)).

### University Lab Workbook & Academic Dataset (Open Access, Zero Student Root Needed)
* **90-Minute Printable 4G LTE & 5G NR University Lab Kit (5-Page A4 PDF + DLT 252 `.pcapng` + BibTeX)** :
  * [English Academic Dataset & Lab Workbook](https://hicelltek.com/en/5g-sa-nsa-wireshark-pcapng-academic-dataset/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Jeu de Traces 5G & Cahier de TP Écoles d'Ingénieurs (Français)](https://hicelltek.com/traces-5g-sa-nsa-wireshark-pcapng-tp-telecom/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)

### Hardware Compatibility & Field Guides (10 Languages)
* **2026 Rootable Qualcomm Snapdragon Hardware Matrix (< 250 EUR / USD)** :
  * [English](https://hicelltek.com/en/rootable-qualcomm-phones-5g-layer3-diag-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Français](https://hicelltek.com/smartphones-qualcomm-root-diagnostic-5g-layer3-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [日本語](https://hicelltek.com/ja/qualcomm-smartphones-root-5g-layer3-diag-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [繁體中文 (台灣)](https://hicelltek.com/zh-tw/qualcomm-smartphones-root-5g-layer3-diag-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [한국어](https://hicelltek.com/ko/qualcomm-smartphones-root-5g-layer3-diag-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Deutsch](https://hicelltek.com/de/qualcomm-smartphones-root-5g-band-lock-diag-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Español](https://hicelltek.com/es/moviles-qualcomm-root-diagnostico-5g-layer3-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Português](https://hicelltek.com/pt/celulares-qualcomm-root-diagnostico-5g-layer3-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [Svenska](https://hicelltek.com/sv/qualcomm-mobiler-root-5g-layer3-faltanalys-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) | [العربية](https://hicelltek.com/ar/hawatif-qualcomm-root-tahleel-5g-layer3-2026/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
* **5G NR / LTE Layer 3 & PCAPNG Field Comparison Guides (10 Languages)** :
  * [English](https://hicelltek.com/en/network-signal-guru-alternative/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [Français](https://hicelltek.com/alternative-network-signal-guru/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [日本語](https://hicelltek.com/ja/network-signal-guru-alternative-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark) ([ローカル5G n79 屋内ウォークテスト・竣工検査ガイド](https://hicelltek.com/ja/local-5g-n79-indoor-walk-test-alternative/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark))
  * [繁體中文 (台灣)](https://hicelltek.com/zh-tw/network-signal-guru-alternative-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [한국어](https://hicelltek.com/ko/network-signal-guru-alternative-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [Deutsch](https://hicelltek.com/de/network-signal-guru-alternative-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [Español](https://hicelltek.com/es/alternativa-network-signal-guru-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [Português](https://hicelltek.com/pt/alternativa-network-signal-guru-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [Svenska](https://hicelltek.com/sv/network-signal-guru-alternativ-5g-volte/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)
  * [العربية](https://hicelltek.com/ar/badil-network-signal-guru-5g/?utm_source=github&utm_medium=repo&utm_campaign=github_wireshark)

## License

Released under the [MIT License](LICENSE).

---
<!-- TAKWA_ECOSYSTEM_BACKLINKS_V2 -->
## Complete 3GPP, Wireshark & Multi-Vendor RAN Engineering Ecosystem

- **Online 3GPP Decoders & Telecom APIs ([hicelltek.com](https://hicelltek.com/en/))**:
  - [Free Online 3GPP Rel-19 RRC & NAS Decoder](https://hicelltek.com/en/decoder/) · [UE Capability Decoder](https://hicelltek.com/en/ue-capability-decoder/) · [TAC & 2G/3G Sunset Readiness Lookup](https://hicelltek.com/en/tac-lookup/) · [Spectrum Allocations Lookup](https://hicelltek.com/en/spectrum-lookup/) · [5G NR PRB Interference Visualizer](https://hicelltek.com/tools/nr-prb-interference-visualizer/)
- **Mobile 2G-5G Field Diagnostics**:
  - [HiCellTek: 5G Signal & Layer 3 on Google Play](https://play.google.com/store/apps/details?id=com.hicelltek.monitor) (Universal Non-Root Mode + Multi-Chipset Expert Root Mode) · [HiCellTek Pro Field, 6-UE Bluetooth 3x2 Controller & HiCellTek Analyzer](https://hicelltek.com/en/pricing/)
- **10 Free Browser 3GPP Simulators & 29 Multi-Vendor RAN Audit Toolkits ([takwasebai.com](https://takwasebai.com/en/))**:
  - [5G Massive MIMO 64T64R & 65ms MAC BFR Calculator](https://takwasebai.com/en/calculators/5g-massive-mimo-beamforming-csi-rs-bfr-calculator/) · [Ericsson / Nokia / Huawei Event A3 Scaling Converter](https://takwasebai.com/en/ericsson-nokia-huawei-event-a3-offset-scaling/) · [All-Access 3GPP & Multi-Vendor RAN Engineering Library](https://takwasebai.com/en/pricing/) · [France 5G NR & 2G Sunset ANFR Observatory](https://github.com/tsebai/france-5g-anfr-observatory)
