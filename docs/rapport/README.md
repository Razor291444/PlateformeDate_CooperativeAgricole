# Rapport : sections LaTeX

Le rapport global n'est pas encore dans le dépôt. Ce dossier contient les passages en Markdown et les sections LaTeX prêtes à inclure.

| Section | Corps | Annexes | Source |
|---|---|---|---|
| L4, fiabilité (C1 à C5) | [`sections/L4_fiabilite.tex`](sections/L4_fiabilite.tex) | [`sections/L4_fiabilite_annexes.tex`](sections/L4_fiabilite_annexes.tex) | `docs/fiabilite/`, C1 à C5 |
| L5, sécurité (C6, C7) | [`sections/L5_securite.tex`](sections/L5_securite.tex) | [`sections/L5_securite_annexes.tex`](sections/L5_securite_annexes.tex) | `docs/fiabilite/`, C6 et C7 |
| Installation (C8) | [`sections/C8_integration.tex`](sections/C8_integration.tex) | [`sections/C8_integration_annexes.tex`](sections/C8_integration_annexes.tex) | [`C8_installation_integree.md`](../fiabilite/C8_installation_integree.md) |
| L3, normalisation (A5) | [`sections/L3_normalisation.tex`](sections/L3_normalisation.tex) | [`sections/L3_normalisation_annexes.tex`](sections/L3_normalisation_annexes.tex) | [`05_normalisation_demontree.md`](../modelisation/05_normalisation_demontree.md) |
| L3, dénormalisation (A6) | [`sections/L3_denormalisation.tex`](sections/L3_denormalisation.tex) | [`sections/L3_denormalisation_annexes.tex`](sections/L3_denormalisation_annexes.tex) | [`passage_rapport_L3_denormalisation.md`](passage_rapport_L3_denormalisation.md) |

[`contribution_ahmed.tex`](contribution_ahmed.tex) est un document de **relecture**, pas le rapport global : il réunit L4, L5 sécurité, C8, leurs annexes et l'ADR-02 ([PDF](contribution_ahmed.pdf)).

Une section ne contient ni `\documentclass`, ni `\usepackage`, ni `\begin{document}`. Le Markdown et le `.tex` se modifient ensemble.

## Inclure

Placer le fichier principal du rapport dans `docs/rapport/`, par exemple `rapport.tex` :

```latex
\input{sections/L3_normalisation}            % dans le corps, à la place de L3
\input{sections/L3_denormalisation}          % juste après
\input{sections/L4_fiabilite}
\input{sections/L5_securite}                 % à côté de la performance d'Amine
\input{sections/C8_integration}              % après L6 et L7

\appendix
\input{sections/L3_normalisation_annexes}    % dans les annexes
\input{sections/L3_denormalisation_annexes}  % dans les annexes
\input{sections/L4_fiabilite_annexes}
\input{sections/L5_securite_annexes}
\input{sections/C8_integration_annexes}
```

Chaque section va avec ses annexes : le corps y renvoie. Sans elles, LaTeX affiche « ?? ». La section A5 cite aussi la section A6 (`sec:a6-denormalisation`).

Tous ces fichiers commencent par `\section`. Si L3 est déjà une section du rapport, remplacer `\section` par `\subsection` dans les fichiers du corps.

## Préambule

```latex
\usepackage[french]{babel}
\usepackage{graphicx}    % images
\usepackage[export]{adjustbox}  % \adjustimage ; l'option export sert à L4, L5 et C8
\usepackage{booktabs}    % filets des tableaux
\usepackage{tabularx}    % tableau des dépendances (A5)
```

Il faut aussi une police avec accents : `fontspec` avec XeLaTeX, LuaLaTeX ou Tectonic ; `\usepackage[utf8]{inputenc}` et `\usepackage[T1]{fontenc}` avec pdfLaTeX. `hyperref` est facultatif et rend les renvois cliquables.

L'ADR-02 s'inclut depuis sa source, sans copier le texte. Il demande aussi `enumitem` et `hyperref` :

```latex
\newcommand{\ADRdansrapport}{}               % avant \begin{document}
\input{../adr/ADR-02-commandes-groupees}     % à l'endroit voulu
```

## Compiler

Depuis `docs/rapport/`, car les chemins des images partent de ce dossier :

```powershell
tectonic rapport.tex
```

Pour la contribution d'Ahmed :

```powershell
tectonic contribution_ahmed.tex
```

Vérifié avec Tectonic 0.17.0 dans un document d'essai non publié. pdfLaTeX n'a pas été essayé. Sur Overleaf, garder la même arborescence : `rapport/`, `preuves/` et `modelisation/` côte à côte.

## Images et placement

| Figure | Image | Mesure | Placement proposé |
|---|---|---|---|
| `fig:a5-decomposition` | `../modelisation/05_decomposition_3nf.pdf` | A5, schéma explicatif | Corps |
| `fig:a5-reconstruction` | `../preuves/a5/A5_04_reconstruction_sans_perte.png` | A5 | Annexes |
| `fig:a5-dependances` | `../preuves/a5/A5_02_dependances_et_redondances.png` | A5 | Annexes |
| `fig:a5-bilan` | `../preuves/a5/A5_05_cas_particuliers_et_bilan.png` | A5 | Annexes |
| `fig:a6-fraicheur` | `../preuves/a6/A6_05_fraicheur.png` | A6 | Corps |
| `fig:a6-echec-acces` | `../preuves/a6/A6_06_echec_et_acces.png` | A6 | Annexes |
| `fig:a6-avant` | `../preuves/amine/l5_07_vue_materialisee_avant.png` | Amine | Annexes, pleine page |
| `fig:a6-apres` | `../preuves/amine/l5_08_vue_materialisee_apres.png` | Amine | Annexes, pleine page |

Les captures d'Amine sont hautes et denses : réduites dans le corps, elles deviendraient illisibles. LaTeX masque seulement leur marge droite, et les fichiers ne sont pas modifiés.

Les figures de L4, L5 et C8 (`fig:c1-…` à `fig:c8-…`) sont toutes dans les annexes. Elles viennent de `../preuves/ahmed/`. Quatre captures larges y sont tournées d'un quart de tour, pour rester lisibles.

Tableaux : `tab:l4-fiabilite`, `tab:l5-profils`, `tab:l5-matrice`, `tab:c8-integration`, `tab:a5-dependances`, `tab:a6-gain` et `tab:a6-cout`. Sections : `sec:l4-fiabilite`, `sec:l5-securite`, `sec:c8-integration`, leurs annexes, `sec:a5-normalisation`, `sec:a5-annexe`, `sec:a6-denormalisation` et `sec:a6-annexe`.

**Longueur du corps :** L4, une page ; L5 sécurité et C8, environ une page et demie ensemble ; A5, un peu moins d'une page, plus le schéma ; A6, environ une page, plus la figure de fraîcheur. Pour gagner de la place dans les 12 pages, déplacer cette figure dans les annexes ; le renvoi suivra.
