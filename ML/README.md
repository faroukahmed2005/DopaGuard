# Rabbit-Hole Session Detection on Smartphone Usage Data

Binary classification of smartphone sessions: is a session a **"rabbit hole"** (`rabbit_hole`) or not (`no_rabbithole`)?
The project solves the same task twice and compares the results:

1. **Classical machine learning**: a calibrated blend of Logistic Regression, Extra Trees and LightGBM.
2. **Deep learning**: a ResNet for tabular data, built with TensorFlow / Keras.

Both approaches use the same data preparation, the same participant-level split and the same feature set, so they can be compared directly.

---

## Folder contents

| File | Description |
|---|---|
| `smartphone_sessions_with_features.csv` | Raw dataset (`;` separated). One row per smartphone session. |
| `Final_Notebook_ML.ipynb` | Machine-learning pipeline: preprocessing, Optuna tuning, Platt calibration, blending, test evaluation. |
| `Final_Notebook_ResNet_DL.ipynb` | Deep-learning pipeline: the same preprocessing and split, followed by a ResNet, F1 threshold and test evaluation. |
| `final_model.joblib` | Saved ML model (3 pipelines, Platt calibrators, decision threshold, tuned parameters, feature names). |

Running `Final_Notebook_ResNet_DL.ipynb` also creates two files next to the notebook:
`resnet_model.keras` (the trained network) and `preprocess_and_threshold.joblib` (the fitted preprocessing and the decision threshold).

---

## Dataset

- **14,395 sessions x 179 columns** from **21 participants** (`studyID`).
- Columns include session timing and length, clicks and scrolls, per-app-category usage (count, time, clicks, scrolls), network and ringer state, the raw event sequence (`f_sequences`), demographics and ESM questionnaire answers.
- Only **labeled sessions** are used: 1,738 sessions (1,289 `no_rabbithole`, 449 `rabbit_hole`, about 26% positive). The remaining sessions have no `target_label` and are dropped.
- Very short sessions (under 10 seconds) are removed.

---

## Pipeline (shared by both notebooks)

1. **Feature extraction from `f_sequences`**: number of app switches, notifications posted, and apps opened right after a notification.
2. **Renaming and unit conversion**: milliseconds to seconds, per-minute click and scroll rates, and the share of the session spent in the Social Media, Visual Entertainment, Communication, Gaming and Internet categories.
3. **Cleaning**: `time_since_last_session_sec = 0` for a participant's first or second session is a missing value rather than a real gap, so it is set to `NaN` and imputed with the training median later.
4. **Split by participant (15 / 3 / 3 train / validation / test)**: no participant appears in more than one set. Among 20,000 random assignments (fixed seed), the one whose validation and test sets each hold about 10% of the sessions, with a class balance close to the overall one, is kept. Only session counts and label rates are used for this choice, never model performance.
5. **Feature engineering (17 original + 21 engineered = 38 features)**, all computed from a single session: log transforms, rates and ratios, category entropy, cyclical hour and weekday encodings (sin / cos), and interaction terms.

---

## Approach 1: Machine learning (`Final_Notebook_ML.ipynb`)

- **Models**: Logistic Regression, Extra Trees, LightGBM, each behind a median imputer and a quantile transformer.
- **Tuning**: Optuna (TPE, 40 trials per model) with grouped 5-fold cross-validation (`StratifiedGroupKFold`, whole participants held out per fold). The objective is the **F1 of the positive class** under an accuracy floor.
- **Calibration and blending**: Platt scaling per model, then the three calibrated probabilities are averaged.
- **Decision threshold**: the threshold with the best rabbit-hole F1 among those with out-of-fold accuracy of at least 0.66.
- **Final model**: refit on train + validation (18 participants) and evaluated once on the 3 unseen test participants. The model is saved as `final_model.joblib`.

## Approach 2: Deep learning (`Final_Notebook_ResNet_DL.ipynb`)

- **Architecture**: a ResNet adapted to tabular data (dense layers instead of convolutions).
  `Dense(64)`, then 3 residual blocks (`BatchNorm -> Dense(128) -> ReLU -> Dropout -> Dense(64) -> Dropout`, added back to the block input through a skip connection), then `BatchNorm -> ReLU -> Dense(1, sigmoid)`.
- **Preprocessing**: median imputation and quantile transformation to a normal distribution, fitted on the training set only.
- **Training**: AdamW (learning rate 1e-3, weight decay 1e-3), batch size 64, up to 200 epochs, class weights for the imbalance, early stopping on validation ROC-AUC (patience 25, best weights restored), and learning-rate reduction on plateau.
- **Decision threshold**: chosen on the validation set (best rabbit-hole F1 with accuracy of at least 0.66). The test set is not used for any choice.

---

## Results on unseen test participants

Positive class = `rabbit_hole`. Each notebook reports the test set it produced when it was run.

| Metric | ML blend | ResNet |
|---|---|---|
| Test sessions | 184 | 171 |
| Rabbit-hole share in test | 27.2% | 28.1% |
| ROC-AUC | 0.707 | 0.662 |
| PR-AUC | 0.540 | 0.558 |
| Precision (rabbit hole) | 0.519 | 0.491 |
| Recall (rabbit hole) | 0.540 | 0.583 |
| **F1 (rabbit hole)** | **0.529** | **0.533** |
| Accuracy | 0.739 | 0.713 |
| Macro-F1 | 0.674 | 0.663 |
| Decision threshold | 0.270 | 0.425 |
| Confusion matrix `[[TN, FP], [FN, TP]]` | `[[109, 25], [23, 27]]` | `[[94, 29], [20, 28]]` |

For reference, always predicting "rabbit hole" would give an F1 of about 0.43 (ML test set) and 0.44 (ResNet test set).

The ML notebook also reports each base model on its own on the test set (fitted on the training participants only, with its own threshold):
Logistic Regression F1 0.455, Extra Trees F1 0.505, LightGBM F1 0.485.

**Reading the results**: the signal in this data is weak and both approaches land at a similar F1 of about 0.53, clearly above the trivial baseline but far from perfect. The test set contains only 3 participants, so these numbers can move noticeably with a different split. Treat the differences between the two approaches as small.

---

## How to run

**Requirements**: Python (the ML notebook was run on 3.13) with `numpy`, `pandas`, `matplotlib`, `seaborn`, `scikit-learn`, `joblib`.
In addition:

- ML notebook: `lightgbm`, `optuna`
- DL notebook: `tensorflow` (2.x with Keras 3)

```bash
pip install numpy pandas matplotlib seaborn scikit-learn joblib lightgbm optuna tensorflow
jupyter notebook
```

Open either notebook from this folder (the CSV must be in the same directory) and run all cells from top to bottom.
The ML notebook includes the Optuna search, so it takes a couple of minutes to run.

## Scoring new sessions

**ML model**

```python
import joblib
bundle = joblib.load("final_model.joblib")      # pipes, platt, threshold, feature_names, params
# X_new = add_features(new_df)                  # add_features is defined in the notebook
# then average the Platt-calibrated probabilities of the three pipelines and compare with bundle["threshold"]
# (see predict_blend in the notebook)
```

**ResNet**

```python
import joblib
from tensorflow import keras

art = joblib.load("preprocess_and_threshold.joblib")
net = keras.models.load_model("resnet_model.keras")

X_new = add_features(new_df)[art["feature_names"]]
p = net.predict(art["preprocess"].transform(X_new).astype("float32")).ravel()
is_rabbit_hole = p >= art["threshold"]
```

Note: `final_model.joblib` was saved with scikit-learn 1.7.2. Loading it with a different scikit-learn version works but prints a version warning; use the same version to be safe.

---

## Notes

- The split is done per participant on purpose. Sessions from the same person are highly similar, so a random session-level split would leak information and give over-optimistic scores.
- Every transformation (imputation, scaling, calibration, thresholds) is fitted without the test set.
- The accuracy floor on the threshold prevents the F1-optimal threshold from flagging almost every session, which would give a high F1 but a useless classifier.
