Here is the definitive, unified **Master UI/UX Architecture Specification** for HelixEdge. 

This document serves as the absolute source of truth. You can hand this directly to your frontend developer, or paste it into an AI UI generator (like v0, Lovable, or Bolt), and it will serve as the strict boundary matrix to prevent any hallucinations, "cyber-hacker" aesthetics, or hardware-crashing code. 

It explicitly includes the corrections to the UX logic flaws from our previous iterations.

***

# HELIXEDGE: MASTER UI/UX ARCHITECTURE SPECIFICATION (V1)
**Target:** Hult Prize Global Finals 2026
**Deployment Hardware:** Core i5, 4GB RAM, 500GB SSD (Offline/Rural)

## PART 1: THE CORE DIRECTIVES (STRICTLY LOCKED)
This application is a medical device, not a consumer web app. The aesthetic is **Authoritative Clinical Calm**. 

1. **Hardware Survival Rule:** Absolute flat 2D geometry. Zero 3D rendering (WebGL), zero CSS drop-shadows, zero gradients, zero glassmorphism. The UI must not consume CPU cycles required by the C++/Rust backend.
2. **Typography Rule:** **Inter** font exclusively. **Strict sentence case** across all UI elements (headings, buttons, labels). No aggressive uppercase text.
3. **Geometry Rule:** **0px border radius** on every component (buttons, inputs, cards). Use **1px solid lines** for structural separation. 
4. **Spacing Rule (Centered Clinical Focus):** Utilize massive negative space to reduce cognitive load. Do not use complex CSS absolute positioning; rely on flexbox/grid gap parameters.

## PART 2: GLOBAL DESIGN SYSTEM (TOKENS)

**Base Canvas:**
* **Light Theme Base:** `Clinical Off-White` (`#F8FAFC`)
* **Dark Theme Base:** `Deep Slate` (`#1E293B`)
* **Structural Borders:** `Muted Slate` (`#CBD5E1` in dark mode, `#94A3B8` in light mode)

**Typography & Accents:**
* **Primary Accent / Action:** `Surgical Teal` (`#0D9488`)
* **Primary Text (Light Base):** `Charcoal` (`#0F172A`)
* **Primary Text (Dark Base):** `Crisp White` (`#F1F5F9`)

**Semantic Triage Colors (Never deviate):**
* **Safe / Clear:** `Emerald` (`#10B981`)
* **Warning / Anomaly:** `Clinical Amber` (`#F59E0B`)
* **Critical / AMR Detected:** `Softened Crimson` (`#EF4444`)

***

## PART 3: SCREEN-BY-SCREEN EXECUTION MATRIX

### Phase 1: Entry & Authentication
**1. Landing Page (Dark Theme)**
* **Structure:** 100vh full bleed. 55% left / 45% right split.
* **Left:** Deep Slate background. Mission text: "Outpace amr. Save lives." CTA: "Initialize diagnostic" (Surgical Teal).
* **Right (CRITICAL CORRECTION):** Clinical Off-White background. Must feature a flat, 2D cascading DNA/genomic stream vector. **Absolutely no EKG/Cardiology heart monitor graphics.**
* **Header:** Deep Slate with Surgical Teal/Deep Slate vector logo.

**2. Auth Flow (Login & Signup)**
* **Structure:** Clinical Off-White background. Massive negative space. 
* **Components:** Strictly centered Charcoal (`#1E293B`) form panel. Brutalist input fields (flat `#F8FAFC` background, 1px bottom border). Surgical teal CTA buttons.

### Phase 2: Data Ingestion (The Hardware Proof)
**3. Patient Intake & Sample Upload Screen**
* **Structure:** Centered 800px column on Clinical Off-White.
* **Form:** Brutalist patient metadata fields (Patient ID, Clinical presentation, Current empirical prescription).
* **Dropzone:** 1px dashed Deep Slate border. Flat folder vector icon. 
* **Data Constraint (CRITICAL PROOF):** Muted subtext explicitly stating: *"Max allowed: 10gb (fastq) / 4gb (cram)."* * **Telemetry Box:** Monospaced local disk/RAM availability below the dropzone to prove offline functionality.

### Phase 3: The Diagnostic Engine (Point of Care)
**4. Mode A: Clinical Dashboard (High-Stress Triage)**
* **Structure:** Clinical Off-White background. Absolute symmetry. Massive negative space. 20% active UI, 80% negative space.
* **The Traffic Light Card:** 600px centered card dictating clinical action. 
* **CRITICAL LOGIC CORRECTION:** * **If Red State (AMR Detected):** The card is Crimson. The top-left "Avoided Prescriptions" box lists contraindicated drugs in Crimson.
    * **If Green State (Clear):** The card is Emerald. The top-left "Avoided Prescriptions" box **must be empty or read "No resistance markers detected."** Do not show red contraindications on a clear scan.
* **Primary Action:** The "Run rapid assay" trigger must be independent and not housed inside the Avoided Prescriptions box.

**5. Mode B: Researcher Dashboard (Data Analytics)**
* **Structure:** Clinical Off-White background. Strict 3-column dense grid. 
* **Left Column:** Flat 2D sparkline SVGs for Read Depth and Q-Score.
* **Center Column:** Real-time AMR hits table with hover-state color shifts.
* **Right Column:** Flat 2D alignment heatmap scaling from Deep Slate to Surgical Teal.
* **Telemetry:** Discrete top-right hardware metrics (CPU Temp, RAM).

### Phase 4: B2G Deliverables (The Macro Proof)
**6. The Final Clinical Report**
* **Structure:** Centered, A4-proportioned white document on a Deep Slate canvas. Thick structural border.
* **Header:** Auto-generated Patient/Run ID, Date, Logo.
* **Body:** Dominant clinical directive (Red or Green). 
* **Proof Component:** Mandatory "Avoided empirical prescriptions" box with explicit visual strikethroughs (red 'X') on failed drugs. 
* **Footer:** 1px lines for clinician signature and medical license number.

**7. MoH Epidemiological Fleet Dashboard (Command Center)**
* **Structure:** Dark Theme (`#1E293B`). Full-bleed, edge-to-edge 3-column grid (20/60/20).
* **Left:** Stacked list of active clinics with Semantic status dots.
* **Center:** Flat, offline 2D vector map of Kenya/Uganda border. No Google Maps APIs. Heatmap overlay (Softened Crimson polygons) tracking live AMR clusters.
* **Right:** Aggregated threat telemetry. Flat Surgical Teal bar charts showing "Avoided prescriptions (Last 30 days)."

***

## PART 4: THE ANTI-HALLUCINATION ENFORCEMENT

If an AI or developer submits a design containing any of the following, the build is to be **rejected immediately**:

1. **Rounded corners** on any UI element.
2. **Gradients, drop-shadows, or glowing neon text** (violates Clinical Calm and consumes render cycles).
3. **Cardiology/EKG vectors** (violates biological accuracy).
4. **Cloud/Sync icons indicating active internet** (violates the offline-first mandate).
5. **Horizontal scrolling** in Mode B or the Command Center.
6. **Red alert text on a Green "Safe" triage card.** This specification is mathematically and operationally finalized. Deploy this to the build team.