# 7. Maintenance

Status: **not started**

## Routine

- **Crashes**: check Xcode Organizer after each release.
- **Bugs**: reproduce, write a failing test, fix, run the quality gate, release.
- **New iOS version**: run all tests on the beta before it ships.
- **Exchange-rate service**: check it still works before each release.

## Known issues

None yet.

## Ideas for later

- Custom categories, budgets, recurring expenses, export, widgets, iCloud sync, Arabic

## Lessons for the next project

- Running three simulators at once overloaded the Mac. Use one at a time.
- Starting the simulator took about 4 of the 6 minutes of each local check. Keep it running, and keep UI tests few.
- SwiftData can behave differently between iOS versions. Test stages that change saving on the oldest version too,
  not only at the end of the feature.
- A simulator showed a blank screen in dark mode, even in Apple's Settings app. Restarting the simulator fixed it. Before
  looking for a bug, check whether another app has the same problem.
- Debug can build when Release does not. The full gate builds both.
- After a macOS update the Mac stays busy for a while. Wait before running checks.
- An older iOS can crash on code that works on the newest one. The iOS 18.4 run found a Swift bug that crashed the app
  when our stores were freed. Run every test there before calling a feature finished.
- Running UI tests in their own job on GitHub was slower (17 minutes instead of 12) and less reliable: each job starts
  a new simulator, and the first app launch on it can time out. Fewer UI tests is what saves time.
