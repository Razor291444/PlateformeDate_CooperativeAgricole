# Rapport : sections LaTeX

Le rapport global n'est pas encore dans le dépôt. Ce dossier contient les passages en Markdown et les sections LaTeX prêtes à inclure.

| Section | Corps | Annexes | Source |
|---|---|---|---|
| L3, normalisation (A5) | [`sections/L3_normalisation.tex`](sections/L3_normalisation.tex) | [`sections/L3_normalisation_annexes.tex`](sections/L3_normalisation_annexes.tex) | [`05_normalisation_demontree.md`](../modelisation/05_normalisation_demontree.md) |
| L3, dénormalisation (A6) | [`sections/L3_denormalisation.tex`](sections/L3_denormalisation.tex) | [`sections/L3_denormalisation_annexes.tex`](sections/L3_denormalisation_annexes.tex) | [`passage_rapport_L3_denormalisation.md`](passage_rapport_L3_denormalisation.md) |

Une section ne contient ni `\documentclass`, ni `\usepackage`, ni `\begin{document}`. Le Markdown et le `.tex` se modifient ensemble.

## Inclure

Placer le fichier principal du rapport dans `docs/rapport/`, par exemple `rapport.tex` :

```latex
\input{sections/L3_normalisation}            % dans le corps, à la place de L3
\input{sections/L3_denormalisation}          % juste après

\appendix
\input{sections/L3_normalisation_annexes}    % dans les annexes
\input{sections/L3_denormalisation_annexes}  % dans les annexes
```

Chaque section va avec ses annexes : le corps y renvoie à trois figures. Sans elles, LaTeX affiche « ?? ». La section A5 cite aussi la section A6 (`sec:a6-denormalisation`).

Tous ces fichiers commencent par `\section`. Si L3 est déjà une section du rapport, remplacer `\section` par `\subsection` dans les fichiers du corps.

## Préambule

```latex
\usepackage[french]{babel}
\usepackage{graphicx}    % images
\usepackage{adjustbox}   % \adjustimage : masque la marge vide des captures
\usepackage{booktabs}    % filets des tableaux
\usepackage{tabularx}    % tableau des dépendances (A5)
```

Il faut aussi une police avec accents : `fontspec` avec XeLaTeX, LuaLaTeX ou Tectonic ; `\usepackage[utf8]{inputenc}` et `\usepackage[T1]{fontenc}` avec pdfLaTeX. `hyperref` est facultatif et rend les renvois cliquables.

## Compiler

Depuis `docs/rapport/`, car les chemins des images partent de ce dossier :

```powershell
tectonic rapport.tex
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

Tableaux : `tab:a5-dependances`, `tab:a6-gain` et `tab:a6-cout`. Sections : `sec:a5-normalisation`, `sec:a5-annexe`, `sec:a6-denormalisation` et `sec:a6-annexe`.

**Longueur du corps :** A5, un peu moins d'une page, plus le schéma ; A6, environ une page, plus la figure de fraîcheur. Pour gagner de la place dans les 12 pages, déplacer cette figure dans les annexes ; le renvoi suivra.
