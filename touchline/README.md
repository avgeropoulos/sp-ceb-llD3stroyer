# Touchline

A soccer coaching scenario app. Open `index.html` in any browser. It is a single file with no
build step and no server, and it works on phones, tablets and laptops.

## Board (for the coach)

* Drag players, the ball and cones around the pitch. Tap a piece to renumber or remove it.
* Build a scenario as a series of **steps**. Each step stores where everything ends up, and the
  app draws the runs and passes between steps and animates them with **Play**.
* Type a caption under the pitch for each step so the coaching point shows during playback.
* Show the full pitch or zoom in on either half, which makes pieces much easier to drag on a
  phone.
* Set either team to a formation (4-4-2, 4-3-3, 4-2-3-1, 3-5-2, 7-a-side, 5-a-side), or add and
  remove pieces one at a time, in the **Pieces** tab.
* **Undo and redo** cover every change, including deleted scenarios.
* Keys: `←` `→` change step, `Space` plays, `Del` removes the selected piece, `Ctrl+Z` and
  `Ctrl+Shift+Z` undo and redo. In the quiz, `A`–`D` answer and `Enter` moves on.
* Scenarios are saved in the browser. **Export all** and **Import** move them between devices,
  and **+ Examples** adds the example scenarios again.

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
