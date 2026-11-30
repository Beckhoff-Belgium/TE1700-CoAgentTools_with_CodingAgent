---
name: plc-library-selection
description: "Complete offline Beckhoff PLC library catalog. Use when the library family for a requested capability is unknown: standard/system services, engineering/testing, measurement, control, motion, connectivity, vision, building automation or industry functions. Not for signature or usage lookup in an already-known library. Separates catalog entries, searchable documentation and target-PLC references without web search."
domains: [plc]
---
# Discover TwinCAT PLC Libraries and Documentation

## Offline discovery workflow

1. Establish the target PLC and requested operation, not just a guessed POU
   name. Read existing callers and referenced-library evidence before proposing
   a new dependency. Reuse an appropriate existing library where possible.
2. Select candidates from the complete catalog snapshot below. The library
   labels, product identifiers and purpose words are offline search terms.
   Do not require web search or browsing any source link.
3. If an exact declaration is needed, use `list_plc_libraries` with
   `target_plc=<project>/<plc>`, then target-scoped `search_plc_pous` /
   `get_plc_library_info`. Reuse current verified evidence and follow the
   library-lookup skill's basic TON/TOF/TP/R_TRIG/F_TRIG exception.
4. For unresolved concepts, call sequences or prerequisites, use `get_doc_index`
   to establish which manuals are actually searchable, unless that evidence is
   already in context. Match the library name and associated product, not only
   an assumed standalone library manual: some libraries are documented under
   their TF product.
5. Use `search_docs` for the library/product and requested capability.
   `grep_search` can locate exact POU names or error strings. Follow the actual
   tool schemas and identifiers returned by the index/search; do not invent
   document paths, section IDs or tool arguments.
6. Use `read_section` on relevant search results for usage, prerequisites and
   version caveats. Compare with the referenced library version before coding.
   Do not retrieve entire manuals merely to duplicate an established signature.

Keep these evidence levels separate:

| Evidence | What it establishes | What it does not establish |
|---|---|---|
| This catalog | Beckhoff lists this library/product in the dated overview | Local docs coverage, target references or runtime readiness |
| `get_doc_index` and documentation results | Which information the connected documentation service exposes | Library availability or compatibility in the target PLC |
| Target-scoped library lookup | Referenced libraries and callable declarations in that PLC | Installed runtime services, license, hardware or correct configuration |

If a manual is missing from the connected documentation service, report a
documentation-coverage gap, not that the library does not exist. A declaration
may still be available through library lookup; unresolved usage questions remain
unresolved. Request the missing documentation or user-provided evidence when
needed rather than depending on a web tool the agent does not have.

## Complete catalog snapshot

All 117 data rows from the Beckhoff PLC Libraries overview, checked 2026-11-02,
are represented below, including grouped names, version labels and repeated
entries in different contexts. There are 131 distinct library identifiers
(version labels and namespace annotations are retained separately in the rows).
This is complete for that page at that date, not every library Beckhoff has ever
shipped or a guarantee of future catalog updates.

The Product column records the overview's associations, not a license grant.
Names and capitalization follow the catalog; confirm actual library/namespace
identifiers through target lookup. Purposes are short original search aids.

### TwinCAT Standard

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_Coupler` | TC1200 | Coupler services and terminal registers |
| `Tc2_DataExchange` | TC1200 | PLC-to-ADS-device data exchange |
| `Tc2_EtherCAT` | TC1200 | EtherCAT master/slave access |
| `Tc2_IoFunctions` | TC1200 | I/O services and Lightbus diagnostics |
| `Tc2_Math` | TC1200 | Additional mathematical operations |
| `Tc2_ProfinetDiag` | TC1200 | Bus diagnostics; verify protocol in the specific manual |
| `Tc2_Standard` | TC1200 | IEC timers, triggers, counters and basic functions |
| `Tc2_SUPS` | TC1200 | UPS control and device support |
| `Tc2_System` | TC1200 | ADS, files, system types, logging and synchronization |
| `Tc2_SystemCX` | TC1200 | CX-specific system capabilities |
| `Tc2_SystemC69xx` | TC1200 | C69xx-specific system capabilities |
| `Tc2_Utilities` | TC1200 | System helpers, PLC/shutdown services and extended string utilities |
| `Tc3_DynamicMemory` | TC1200 | Dynamic-memory management |
| `Tc3_EtherCATDiag` | TC1200 | Extended EtherCAT slave diagnostics |
| `Tc3_EventLogger` | TC1200 | Structured TwinCAT event reporting |
| `Tc3_IoLink` | TC1200 | IO-Link communication |
| `Tc3_IPCDiag` | TC1200 | Beckhoff IPC diagnostics |
| `Tc3_JsonXml` | TC1200 | JSON/XML document creation and parsing |
| `Tc3_Module` | TC1200 | Derived TcCOM module FBs |

### Engineering Extensions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_RealtimeMonitoring` | TE1010 | Custom Realtime Monitor markers |

### System Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_PlcTestFramework`, `Tc3_PlcTestUtilitiesGeneric` | TF1140 | PLC testing framework and utilities |

### Measurement Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_AnalyticsCommunication` | TF3500 | Process/application data recording |
| `Tc3_Analytics` | TF3510 | Analytics algorithms |
| `Tc3_AnalyticsStorageProvider` | TF3520 | Binary analytics storage |
| `Tc3_CM` | TF3600 | Condition-monitoring algorithms |
| `Tc3_CM_Base` | TF3600 | Condition-monitoring base library |
| `Tc3_MultiArray` | TF3600 | Multi-array support in the condition-monitoring family |
| `Tc3_PowerMonitoring` | TF3650 | Current/voltage and power evaluation |
| `Tc3_Filter` | TF3680 | Digital signal filtering |
| `Tc3_Weighing` | TF3685 | Weight measurement |
| `Tc3_MLL` | TF38x0 | ML/NN inference runtime control |
| `Tc3_MlServer` | TF3820 | Machine Learning Server model execution |
| `Tc2_SPA` | TF3900 | Solar position calculation |

### Control Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_ControllerToolbox` | TF4100 | Control applications |
| `Tc2_TempController` | TF4110 | Temperature control |
| `Tc3_Speech` | TF4500 | Speech recognition and text-to-speech |

### Motion: Drive communication

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_Drive` | TC1250 | Drive functions and FBs |
| `Tc3_DriveMotionControl` | TC1200 | Servo-terminal-based motion applications |

### Motion: TwinCAT NC2 libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_MC2` | TC1250 | PLCopen-style motion commands |
| `Tc2_MC2_Drive` | TC1250 | Drive access through an MC2 axis structure |
| `Tc3_MC2_AdvancedHoming` | TC1250 | Custom homing sequences |
| `Tc3_MC2_AdvancedHoming_XFC` | TF5065 | Advanced homing with XFC |
| `Tc2_MC2_XFC`, `Tc2_NciXFC` | TF5065 | Time/position-accurate XFC signal handling |
| `Tc2_MC2_Camming` | TF5050 | Cam-table handling |
| `Tc2_MC2_FlyingSaw` | TF5055 | Flying-saw applications |
| `Tc2_NcFifoAxes` | TF5060 | External position-setpoint streams for axis groups |
| `Tc2_NCI` | TC1260, TF5100 | Interpolation-group configuration |
| `Tc2_PlcInterpolation` | TF5100 | Interpolated motion without G code |
| `Tc2_NciXFC` | TF5065 | NCI/XFC signal handling; also listed with MC2_XFC |
| `Tc2_NcKinematicTransformation` | TF5110-TF5113 | Kinematic transformations |
| `Tc3_McCollisionAvoidance` | TF5410 | PTP motion with 1D collision avoidance |
| `Tc3_McCompensations` | TF5410 | Geometric compensation |
| `Tc3_McCoordinatedMotion` | TF5420 | MC groups and interpolated pick-and-place |
| `Tc2_NC` | TC1250 | PTP axis structures and commands |
| `Tc2_NcDrive` | TC1250 | SoE drive access |

### Motion: Cross-platform NC2 and MC3 libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_Physics` | TC1200 | Spatial and geometric operations |
| `Tc3_Mc3Definitions` | TF5400 | Shared motion data types |

### Motion: TwinCAT MC3 libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_Mc3Base`, `Tc3_Mc3Pt` | TF5500 | PLCopen MC3 programming and migration |
| `Tc3_Mc3Camming` | TF5550 | MC3 cam loading and coupling |
| `Tc3_Mc3FluidPower` | TF5560 | Fluid-power filtering, limits, lag and sensors |
| `Tc3_Mc3PlanarMotion` | TF5430 | XPlanar mover control |

### Motion: Third-party robot communication

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_mxAutomation` | TF5120 | KUKA robot-controller communication |
| `Tc3_uniValPlc` | TF5130 | Staubli robot-controller communication |

### Motion: CNC libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_CncHli` | TF5200 | CNC HLI access |
| `Tc2_CncPlcopenP4` | TF5200 | CNC NC-program/job management |

### Motion: Further libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `TC2_Hydraulics` | TF5810 | Hydraulic-axis positioning |

### Motion: Industry libraries

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_PackML` | TC1250 | Legacy PackML; catalog says not for current projects |
| `Tc3_PackML V2` | TC1250 | PackML model associated with OMAC 2015 |
| `Tc3_PackML V3` | TC1250 | PackML model associated with OMAC 2022 |

### Connectivity Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_OpcUa` | TF6100 / OPC UA Server | PLC-side UA communication in the server context |
| `Tc3_PLCopen_OpcUa`, `Tc2_OpcUa` | TF6100 / OPC UA Client | PLC-side UA client communication |
| `Tc3_EtherCATExtSync` | TF6225 | Internal/external clock synchronization |
| `Tc2_ModbusSrv` | TF6250 | Modbus TCP communication |
| `Tc2_ModbusRTU` | TF6255 | Modbus RTU communication |
| `Tc2_EthernetIP` | TF6281 | EtherNet/IP scanner communication |
| `Tc2_FTP` | TF6300 | FTP communication, Tc2 library |
| `Tc3_FTP` | TF6300 | FTP communication, Tc3 library |
| `Tc2_TcpIp` | TF6310 | PLC TCP clients/servers |
| `Tc2_SerialCom` | TF6340 | Serial device communication |
| `Tc2_SMS`, `Tc2_SMTP` | TF6350 | SMS and SMTP messaging |
| `Tc2_Database`, `Tc3_Database` | TF6420 | Database Server access/configuration |
| `Tc2_XmlDataSrv` | TF6421 | XML Server file access |
| `Tc2_IEC60870_5_10x` | TF6500 | IEC 60870 communication |
| `Tc3_Acsi`, `Tc3_Collections`, `Tc3_Gse`, `Tc3_iec61850`, `Tc3_iec61850_8_1`, `Tc3_Mms`, `Tc3_Rfc1006`, `Tc3_Sockets`, `Tc3_Tpkt`, `Tc3_Ulosi`, `Tc2_TcpIp namespace`, `Tc2_System namespace` | TF6510 | IEC 61850 stack; namespace annotations are catalog labels |
| `Tc2_RFID` | TF6600 | RFID reader communication |
| `Tc2_S5S7Com` | TF6610 | S5/S7 communication |
| `Tc3_S7Comm` | TF6620 | Siemens S7 data exchange |
| `Tc3_IotBase` | TF6701 | MQTT broker communication |
| `Tc3_iotFunctions` | TF6710 | Cloud-service communication |
| `TC3_IotCommunicator` | TF6730-TF6735 | IoT Communicator app communication |
| `Tc3_OCPP` | TF6771 | OCPP communication |

### Vision Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_vision` | TF7000-TF7800 | Machine vision |

### Building Automation Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc2_DMX` | TC1200 | DMX terminals |
| `Tc2_EIB` | TC1200 | EIB terminals |
| `Tc2_EnOcean` | TC1200 | EnOcean terminals |
| `Tc2_GENIbus` | TC1200 | GENIbus terminals |
| `Tc2_LON` | TC1200 | LON terminals |
| `Tc2_MBus` | TC1200 | M-Bus terminals |
| `Tc2_MPBus` | TC1200 | MP-Bus terminals |
| `Tc2_SMI` | TC1200 | SMI terminals |
| `Tc3_BA_Common` | TC1200 | Controllers and sequence linking |
| `Tc3_BA2_Common` | TC1200 | Shared TF8020/TF8040 communication |
| `Tc3_DALI` | TC1200 | DALI terminals |
| `Tc2_HVAC` | TF8000 | HVAC applications |
| `Tc2_BABasic` | TF8010 | Basic room/building automation |
| `Tc3_BACnetRev14` | TF8020 | BACnet controller engineering/configuration |
| `Tc3_XBA`, `Tc3_BA2`, `Tc3_BA`, `Tc2_BA` | TF8040 | HVAC, room and building control |
| `Tc3_LS` | TF8050 | Light Solution lighting control |

### Industry-specific Functions

| Library/catalog label | Product | Search purpose |
|---|---|---|
| `Tc3_PlasticBaseApplication` | TF85xx | Plastics-machine technology functions |
| `PfwLib_Processing` | TF8540 | Plastic Processing Framework projects |
| `Tc3_PlasticFunctions` | TF8560 | Plastics-related motion technology |
| `Tc3_AES70` | TF8810 | AES70/OCA device communication |
| `Tc2_KL85xx` | KL85xx operating modules | Operating-module configuration |
| `Tc3_PJLink` | TwinCAT 3 / PJLink | Projector communication |
| `Tc3_QRC` | TwinCAT QRC communication | QRC client communication |
| `Tc3_RRCS` | TwinCAT 3 RRCC communication (catalog label) | Riedel RRCS server communication |
| `Tc3_sACN` | TwinCAT 3 / sACN | ANSI E1.31-2018 IP lighting; extends TF6310 |

## Important selection boundaries

- `Tc2_` is not evidence that a library is TwinCAT-2-only. The TwinCAT 3
  catalog explicitly lists many Tc2 libraries. Do not rename them to `Tc3_`.
- A library name, namespace, TF/TE/TC product identifier and POU name are
  different things. A catalog product label is not a callable symbol or
  sufficient evidence of a source namespace.
- The catalog separates NC2, MC3, CNC, drive and robotics libraries.
  Do not substitute similarly named motion blocks across those families.
- The catalog marks the original `Tc3_PackML` as unsuitable for current
  projects and lists V2/V3 variants tied to different OMAC models. Establish
  the model/version used by the project; do not blindly migrate it or use a
  display label as an ST identifier.
- A general catalog description can omit capabilities or prerequisites.
  Use the library's searchable documentation to resolve uncertainty. For
  example, the overview's Tc2_ProfinetDiag prose names PROFIBUS; do not resolve
  that inconsistency by guessing the supported protocol.
- A referenced PLC library does not prove that its required runtime service,
  configuration, device support or license is present. State these separately.
- If a required library is absent from the target PLC, add the reference with
  `plc_add_library` when your tools include it, then repeat the target-scoped
  lookup before coding. Without that tool, or if adding fails because the
  library is not installed, report the unresolved dependency and options.
  No tool can install or license a product. Do not write code known to
  reference an unavailable symbol, edit project XML as a workaround or
  reimplement vendor blocks.
- Documentation describes how to use an API, not authorization to run it.
  File writes, PLC shutdown, axis commands and other side effects remain
  subject to the task, tool permissions and connected-system constraints.

## Information to establish before implementation

Record the selected library and target-referenced version, verified symbol,
relevant usage section, configuration prerequisites and remaining gaps. For
asynchronous blocks, establish triggering, cyclic servicing, terminal statuses,
buffer lifetime and error handling before adapting an example.

Do not repeat signature lookup or documentation searches whose relevant,
target-specific evidence is already in context. Do not turn ordinary basic-block
edits into a survey of this catalog.

## Source snapshot and maintenance

Curated from the Beckhoff Information System
[PLC Libraries overview](https://infosys.beckhoff.com/content/1033/tcinfosys3/4340797963.html),
checked 2026-11-02. The URL is provenance, not a runtime retrieval requirement.
The complete name/product index uses original concise purpose summaries, not
copied descriptions or callable signatures.

When refreshing this snapshot, compare every source data row, grouped name,
version label and product association, including HTML row-spanned cells.
Checking only total row count or a handful of common libraries is insufficient.
Do not silently remove legacy entries that a user's project may still reference.

Extended-string guidance is also described in TE1000, *TwinCAT 3 | PLC*,
section 18.3.5.7 "Strings". Use target-scoped library declarations and the
connected documentation service for current API details. No local absolute
manual path or web-search capability is required by this skill.
