---
layout: project
title: Green ammonia in Iceland, alkaline vs solid-oxide electrolysis
summary: Techno-economic and carbon-footprint comparison of a 100,000 t/year geothermal-powered green ammonia plant in Iceland with alkaline (AWE) or solid-oxide (SOEC) electrolysis, modelled in Aspen Plus.
card: "Aspen Plus models, heat integration and LCOA of a geothermal green-ammonia plant: AWE against SOEC."
context: DTU · 41418 Green Fuels and Power-to-X
date_label: May 2026
team: Group of 6, with Areti Dimitriou, Björn Skarphéðinsson, Orri Freyr Ingimundarson, Trausti Lúkas Adamsson and Örvar Ernir Elvarsson
tools: [Aspen Plus, Pinch analysis, Techno-economic analysis, Python]
order: 14
cover: images/cover-aspen.png
math: true
---

## Problem

Ammonia production causes almost 2% of global CO₂ emissions, mainly because its hydrogen comes from fossil fuels. Iceland has abundant geothermal electricity and heat, which makes it a natural place to test green ammonia. The project compared two ways to make the hydrogen, alkaline water electrolysis (AWE) and solid-oxide electrolysis (SOEC), for the same plant producing 100,000 t of ammonia per year.

## Method

- **Process models** in Aspen Plus, with the same system boundaries for both routes: water electrolysis for H₂, cryogenic air separation for N₂ and a Haber–Bosch synthesis loop.
- **Energy and heat integration**: electrical and thermal demand by section, then composite and grand composite curves to find the remaining hot and cold utilities.
- **Economics**: CAPEX, OPEX and levelised cost of ammonia (LCOA), with sensitivity to electricity price, discount and SOEC fixed O&M.
- **Carbon footprint**: geothermal emissions plus electrolyser manufacturing over the plant lifetime.

<figure>
  <img src="images/aspen-flowsheet.png" alt="Aspen Plus flowsheet of the water and electrolysis section">
  <figcaption>Aspen Plus flowsheet of the water treatment and electrolysis section.</figcaption>
</figure>

## Results

The electrolyser dominates everything. AWE needs about 120 MW of electricity; SOEC needs 88 MW but also 26 MW of high-temperature heat for steam, so it moves part of the demand from electricity to heat.

<figure>
  <img src="images/energy-breakdown.png" alt="Bar chart of energy input: AWE all electricity, SOEC less electricity plus heat">
  <figcaption>Energy input of the electrolyser branch: electricity and heat.</figcaption>
</figure>

After heat integration AWE needs no hot utility but about 24.5 MW of cooling, while SOEC needs 1.4 MW of hot utility and 9 MW of cooling. The electrolysis section is almost 90% of OPEX in both cases.

<figure>
  <img src="images/opex-breakdown-awe-soec.png" alt="OPEX breakdown into electricity cost and fixed O&M for AWE and SOEC">
  <figcaption>OPEX breakdown: electricity cost and fixed O&M.</figcaption>
</figure>

| Indicator | AWE | SOEC |
|---|---|---|
| Total CAPEX | 3.44 bn DKK | 3.12 bn DKK |
| Total OPEX | 785 M DKK/year | 749 M DKK/year |
| LCOA | 10,139 DKK/t | 9,565 DKK/t |
| Carbon intensity of H₂ | 1.59 kg CO₂/kg | 1.17 kg CO₂/kg |

SOEC comes out cheaper in the base case, but the ranking is not unconditional: it depends mainly on the electricity price and on the fixed O&M assumed for SOEC. At low electricity prices AWE becomes more competitive.

<figure>
  <img src="images/lcoa-electricity-price-sensitivity-original-only.png" alt="LCOA against electricity price for AWE and SOEC, both increasing linearly">
  <figcaption>LCOA against electricity price.</figcaption>
</figure>

<figure>
  <img src="images/soec-sensitivity.png" alt="SOEC LCOA against fixed O&M percentage, decreasing as O&M decreases">
  <figcaption>SOEC LCOA against the fixed O&M share.</figcaption>
</figure>

<figure>
  <img src="images/total-GHG-emissions-AWE-SOEC.png" alt="Lifetime CO2 emissions, higher for AWE than SOEC">
  <figcaption>Lifetime CO₂ emissions of the two configurations.</figcaption>
</figure>

## Takeaway

AWE is simpler, more mature and easier to manage thermally; SOEC uses less electricity, integrates heat better and is cheaper in the base case, but depends on heat availability, O&M costs and long-term reliability. The choice is set by the cost structure and the operating assumptions, not by efficiency alone.

<p class="note">Group project, DTU course 41418, with Areti Dimitriou, Björn Skarphéðinsson, Orri Freyr Ingimundarson, Trausti Lúkas Adamsson and Örvar Ernir Elvarsson.</p>
