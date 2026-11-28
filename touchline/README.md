# Touchline

A soccer coaching scenario app. Open `index.html` in any browser. It is a single file with no
build step and no server, and it works on phones, tablets and laptops.

## Board (for the coach)

* Drag players, the ball and cones around a full pitch.
* Build a scenario as a series of **steps**. Each step stores where everything ends up, and the
  app draws the runs and passes between steps and animates them with **Play**.
* Give each step a caption so the coaching point shows during playback.
* Set either team to a formation (4-4-2, 4-3-3, 4-2-3-1, 3-5-2, 7-a-side, 5-a-side), or add and
  remove pieces one at a time.
* Scenarios are saved in the browser. **Export all** and **Import** move them between devices.

## Quiz (for the players)

* Add one or more multiple-choice questions to a scenario. Each has a step to pause after, up
  to four answers (A to D), one correct answer and an explanation.
* The ⌖ button next to an answer puts it on the pitch as a lettered spot. Drag the spot to where
  that choice happens, such as the space to pass into.
* In Quiz mode the play runs to the first pause and the player answers by tapping an answer or
  its letter on the pitch. The play then carries on to the next question, or to the end. A score
  is shown when all questions are done.
* **Copy player link** puts one scenario and its questions into a link. Opening it goes
  straight to the quiz. The scenario travels inside the link, so the page must be hosted somewhere
  the players can reach (for example GitHub Pages) for the link to work for them.

Three example scenarios are included on first run.

![Board](docs/board.png)

![Quiz](docs/quiz.png)
