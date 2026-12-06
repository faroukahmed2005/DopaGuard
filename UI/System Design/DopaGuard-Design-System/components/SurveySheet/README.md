# SurveySheet

The daily survey content (file 05 #11): the top 2 apps of the day rated in one tap, plus "Is DopaGuard helping?" every 3 days.

- Props: `apps` ([{app, time, value}]), `onAnswer(index, value)`, `askHelping`, `helping`, `onHelping`. `SurveyRow` is exported for single rows.
- Answers: 😊 Useful / 😐 Mixed / 😞 Wasted as a 3-way segmented control (44px tall). Selected = `primary` fill.
- Every row is optional and **Skip** is always visible. Never block the user on the survey.
- Opened as a `BottomSheet` from the 21:30 notification, or embedded in the Limit `LockScreen`.
- The three emoji are the only emoji in the app's controls; they help one-tap answers.
