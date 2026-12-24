# Rapport : sections LaTeX

Le rapport global n'est pas encore dans le dépôt. Ce dossier contient les passages en Markdown et les sections LaTeX prêtes à inclure.

| Section | Corps | Annexes | Source |
|---|---|---|---|
| L3, dénormalisation (A6) | [`sections/L3_denormalisation.tex`](sections/L3_denormalisation.tex) | [`sections/L3_denormalisation_annexes.tex`](sections/L3_denormalisation_annexes.tex) | [`passage_rapport_L3_denormalisation.md`](passage_rapport_L3_denormalisation.md) |

Une section ne contient ni `\documentclass`, ni `\usepackage`, ni `\begin{document}`. Le Markdown et le `.tex` se modifient ensemble.

## Inclure

Placer le fichier principal du rapport dans `docs/rapport/`, par exemple `rapport.tex` :

```latex
\input{sections/L3_denormalisation}          % dans le corps, à la place de L3

\appendix
\input{sections/L3_denormalisation_annexes}  % dans les annexes
```

Inclure les deux : le corps renvoie à trois figures des annexes. Sans elles, LaTeX affiche « ?? ».

Les deux fichiers commencent par `\section`. Si L3 est déjà une section du rapport, remplacer `\section` par `\subsection` dans le corps.

## Préambule

```latex
\usepackage[french]{babel}
\usepackage{graphicx}    % images
\usepackage{adjustbox}   % \adjustimage : masque la marge vide des captures
\usepackage{booktabs}    % filets des tableaux
```

Il faut aussi une police avec accents : `fontspec` avec XeLaTeX, LuaLaTeX ou Tectonic ; `\usepackage[utf8]{inputenc}` et `\usepackage[T1]{fontenc}` avec pdfLaTeX. `hyperref` est facultatif et rend les renvois cliquables.

## Compiler

Depuis `docs/rapport/`, car les chemins des images partent de ce dossier :

```powershell
tectonic rapport.tex
```

Vérifié avec Tectonic 0.17.0 dans un document d'essai non publié. pdfLaTeX n'a pas été essayé. Sur Overleaf, garder la même arborescence : `rapport/` et `preuves/` côte à côte.

## Images et placement

| Figure | Image | Mesure | Placement proposé |
|---|---|---|---|
| `fig:a6-fraicheur` | `../preuves/a6/A6_05_fraicheur.png` | A6 | Corps |
| `fig:a6-echec-acces` | `../preuves/a6/A6_06_echec_et_acces.png` | A6 | Annexes |
| `fig:a6-avant` | `../preuves/amine/l5_07_vue_materialisee_avant.png` | Amine | Annexes, pleine page |
| `fig:a6-apres` | `../preuves/amine/l5_08_vue_materialisee_apres.png` | Amine | Annexes, pleine page |

Les captures d'Amine sont hautes et denses : réduites dans le corps, elles deviendraient illisibles. LaTeX masque seulement leur marge droite, et les fichiers ne sont pas modifiés.

Tableaux : `tab:a6-gain` et `tab:a6-cout`. Sections : `sec:a6-denormalisation` et `sec:a6-annexe`.

**Longueur :** environ une page, plus la figure de fraîcheur. Pour gagner de la place dans les 12 pages, déplacer cette figure dans les annexes ; le renvoi suivra.
