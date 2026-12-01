---
layout: project
title: Leaf springs of a historic Turin tram
summary: Bachelor's thesis on the 3D modelling and structural verification of the primary and secondary leaf springs of a historic Turin tram under restoration, from on-site surveys and archive drawings to analytical and finite-element stiffness.
card: On-site surveys, SolidWorks models and stiffness calculations for the leaf springs of a historic tram under restoration.
context: Bachelor's thesis · Politecnico di Torino
date_label: 2024
team: Individual thesis, supervised by Prof. Nicolò Zampieri and Prof. Nicola Bosso
tools: [SolidWorks, Ansys, Leaf-spring theory, On-site survey]
order: 17
cover: images/cover-tram-spring.jpg
math: true
category: mechanical
key_result: "The semi-elliptical model comes within 14% of the nominal stiffness, and the finite-element result within 0.4% of the semi-elliptical value."
---


## Problem

The Associazione Torinese Tram Storici is restoring a historic Turin tram, with 2700-series bogies and 500- and 600-series car bodies. The primary and secondary leaf springs sit on the bogies. To rebuild or replace its suspension, the leaf springs had to be known in detail: their geometry, their material and above all their stiffness. The thesis started from the real springs and the original drawings to build 3D models and check how well simple formulas predict their stiffness.

## Survey and models

The springs were measured on the tram at the GTT depot in Collegno and compared with the original two-dimensional drawings kept in the GTT archives. From the surveys and the drawings, the primary spring (8 leaves) and the secondary spring (12 leaves), with their clamps and shackles, were modelled in SolidWorks.

<figure>
  <img src="images/primary-spring-photo.jpg" alt="Rusty primary leaf spring mounted on the tram bogie">
  <figcaption>The primary leaf spring on the 2700-series bogie.</figcaption>
</figure>

<figure>
  <img src="images/primary-spring-survey.jpg" alt="Photo of the primary spring with the measured dimensions marked by arrows and letters">
  <figcaption>Dimensions surveyed on the primary spring.</figcaption>
</figure>

<figure>
  <img src="images/shackle-measurement.jpg" alt="Measuring the shackle pin diameters with a tape measure">
  <figcaption>Measuring the shackles on site.</figcaption>
</figure>

<figure>
  <img src="images/cad-primary-spring.png" alt="SolidWorks model of the primary leaf spring with clamps and shackles">
  <figcaption>SolidWorks model of the primary leaf spring.</figcaption>
</figure>

<figure>
  <img src="images/cad-secondary-spring.png" alt="SolidWorks model of the secondary leaf spring">
  <figcaption>SolidWorks model of the secondary leaf spring.</figcaption>
</figure>

## Stiffness

The stiffness was calculated analytically for four idealised plan shapes of the leaf pack (rectangular, triangular, trapezoidal and semi-elliptical) and compared with the nominal value derived from the original drawings. For the primary spring it was also computed with a finite-element model in Ansys.

| Primary spring | Stiffness [kN/mm] | Error vs nominal |
|---|---|---|
| Nominal (drawings) | 1.64 | – |
| Trapezoidal plan | 0.79 | 52% |
| Triangular plan | 0.70 | 60% |
| Rectangular plan | 1.06 | 35% |
| Semi-elliptical | 1.41 | 14% |
| Finite elements | 1.40 | 14% |

The result depends strongly on the assumed shape. The semi-elliptical model is the closest to the nominal value for both springs (for the secondary spring the difference is negligible), and the finite-element result agrees with it to within 0.4%. Choosing the wrong idealisation would give a suspension far too soft or too stiff.

## Limitations

The analytical formulas idealise the leaf pack and ignore friction between the leaves; the finite-element model covers the primary spring only.

## What I learned

Original drawings and on-site measurements rarely agree perfectly: reconciling them is part of the design work.

<p class="note">Bachelor's thesis in Mechanical Engineering, Politecnico di Torino, A.Y. 2023/2024, supervised by Prof. Nicolò Zampieri and Prof. Nicola Bosso, for the Associazione Torinese Tram Storici. Photos taken by me on site at the GTT depot in Collegno.</p>
