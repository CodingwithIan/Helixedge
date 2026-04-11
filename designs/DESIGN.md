# Design System Document: Precision Clinical Editorial

## 1. Overview & Creative North Star
**The Creative North Star: The Precision Ledger**

This design system moves away from the friendly, rounded "SaaS-standard" aesthetic to embrace a high-end, editorial experience that mirrors the gravity of clinical genomics. We are not building a generic dashboard; we are crafting a **Precision Ledger**. 

The aesthetic is "Clinical Authority"—cold, calculated, and impeccably organized. We achieve this through **Organic Brutalism**: using 0px border radii and technical 1px lines to create a sense of architectural structure, while using intentional asymmetry and vast negative space to provide breathing room. It is a 2D technical environment where information is the hero, and the UI is a silent, sophisticated framework.

---

## 2. Colors
Our palette is rooted in the tension between "Resilient Slate" and "Surgical Teal." It is designed to feel sterile but premium, avoiding the "hospital blue" tropes in favor of deep, intellectual teals and slate grays.

### Tonal Foundations
*   **Primary (#00685f):** Our "Surgical Teal." Use this sparingly for high-intent actions and primary brand moments. It represents the "Edge" in our identity—sharp and purposeful.
*   **Surface Hierarchy:**
    *   `surface`: #f7f9fb (The base canvas).
    *   `surface_container_low`: #f2f4f6 (Primary layout partitioning).
    *   `surface_container_high`: #e6e8ea (Nested data panels).
*   **Semantic Accents:** Use `error` (#ba1a1a), `tertiary` (#924628/Amber), and `emerald` (#10B981) only for data status. They must never be used for decorative purposes.

### The "No-Line" Sectioning Rule
While the brand identity uses structural borders for technical data, **do not use lines to separate major page sections.** Major layout shifts must be defined by background color transitions (e.g., a `surface_container_low` sidebar flush against a `surface` main content area). This creates a "monolithic" feel that is far more premium than a grid of boxed containers.

### The Glass & Gradient Rule
To prevent the "flat" look from feeling "cheap," main CTAs or high-level hero sections should utilize a subtle linear gradient: `primary` (#00685f) to `primary_container` (#008378). For floating technical overlays (like genome tooltips), use **Glassmorphism**: `surface_container_lowest` at 85% opacity with a `20px` backdrop blur.

---

## 3. Typography
We use **Inter** exclusively. To maintain clinical authority, we adhere to a **strict sentence case** policy. Title case is prohibited as it feels too "marketing-heavy."

*   **Display (Display-LG/MD):** Use for high-level data summaries. Letter spacing should be set to `-0.02em` to feel dense and authoritative.
*   **Headlines (Headline-SM):** Our primary editorial voice. Set these in `on_surface_variant` (#3d4947) to reduce optical vibration against the off-white background.
*   **Labels (Label-MD/SM):** These are our "Technical Specs." Use `0.05em` letter spacing and `on_secondary_container` (#586377) to mimic the look of printed lab reports.
*   **Hierarchy:** Always prioritize a large Display value next to a small Label value. This "High-Contrast Scale" is the hallmark of high-end editorial design.

---

## 4. Elevation & Depth
In this system, depth is a function of **Tonal Layering**, not shadows. We treat the interface as a series of stacked, physical sheets of laboratory grade material.

*   **The Layering Principle:** Depth is achieved by "stacking" tiers. A `surface_container_lowest` card should sit atop a `surface_container_low` section. The "lift" comes from the slight shift in HEX value, not a drop shadow.
*   **Ambient Shadows:** If an element *must* float (e.g., a critical diagnostic modal), use an ultra-diffused shadow: `0px 24px 48px rgba(25, 28, 30, 0.06)`. The shadow is a tinted version of our `on_surface` color to feel like natural ambient light.
*   **The "Ghost Border" Fallback:** For internal data structures (tables/grids), use a "Ghost Border." This is 1px solid `outline_variant` (#bcc9c6) at **20% opacity**. This provides the "1px structural border" requested by the brand without cluttering the visual field. 100% opaque borders are strictly forbidden for layout.

---

## 5. Components

### Buttons
*   **Style:** 0px border radius (Sharp).
*   **Primary:** `primary` background with `on_primary` text. No shadow.
*   **Secondary:** `outline` (at 30% opacity) ghost button. Technical and understated.
*   **Interaction:** On hover, the background should shift to `primary_container`. No "pop" or "lift" animations; use simple, high-speed opacity fades (150ms).

### Input Fields
*   **Structure:** 1px solid `outline` (#6d7a77) border. This is the only place where a full-opacity structural border is encouraged.
*   **States:** On focus, the border transitions to `primary` (#00685f). Labels must be `label-sm` positioned precisely 4px above the input box, never floating inside.

### Cards & Data Modules
*   **The Divider Prohibition:** Never use horizontal rules (`<hr>`) to separate list items. Use 16px or 24px of vertical whitespace or a subtle background shift between `surface` and `surface_container_low`.
*   **Technical Chips:** Square corners. Use `secondary_container` backgrounds with `on_secondary_container` text. These should look like physical labels applied to a file.

### Diagnostic Tooltips
*   **Context:** Use for genomic markers. 
*   **Style:** `inverse_surface` background with a 1px `primary` left-edge accent. This creates a "Technical Highlight" effect that draws the eye to critical data.

---

## 6. Do's and Don'ts

### Do
*   **Do** use strict sentence case (e.g., "Patient record updated," not "Patient Record Updated").
*   **Do** leverage asymmetry. If a data column is thin, let the negative space exist. Don't stretch elements to fit a generic 12-column grid.
*   **Do** align all text to a rigid baseline. The precision of the alignment is what conveys "Trust."
*   **Do** use the `primary` teal as a surgical "scalpel"—tiny hints of color in a sea of slate to draw attention to what matters.

### Don't
*   **Don't** use any border radius. Even a 2px radius breaks the technical authority of this system.
*   **Don't** use standard "drop shadows" on cards. Rely on tonal shifts between surfaces.
*   **Don't** use icons without labels. In a clinical environment, ambiguity is a failure.
*   **Don't** use 100% opaque black. Use `on_surface` (#191c1e) for all primary text to maintain a sophisticated, ink-on-paper contrast.