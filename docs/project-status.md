# RIDE Fall 2026

UT Dallas RIDE project folder. Started Sept 17, 2026.

## Where things stand

- **Project picked: Beamforming Network.** Team: Ayan Basheer, Dhruv Patel, Mamadou Balde.
- **Team project:** RF Signal Direction Finder and Beam Steering System (Mamadou's proposal, agreed Sept 17). See `02 Project Selection/04 Team Proposal - RF Direction Finder.md`.
- **Budget: $100 per group.** The course documents are a guide; we choose our own specs and borrow lab equipment.
- **Recommended build (about $85):** 2.45 GHz, 1.6 mm FR-4, four printed patch antennas, a 4x4 Butler matrix, a 3-switch beam selector, an AD8318 power detector, and an nRF24L01+ beacon. Details, parts list, and timeline: `02 Project Selection/05 Proposal Review and Build Plan.md`.
- **Intro deck:** `07 Presentations/RF Direction Finder - Intro Deck.pdf` (11 slides: project intro, what we have, two build options, tracks, timeline, cost, end goal). The editable version lives in Claude as the "RF Direction Finder" slide deck.
- **Next due: Understanding Summary, Friday Sept 18, 2026 (15% of the grade).** Draft in `03 Reports/Understanding Summary - DRAFT.md`.
- **Decide this week:** confirm frequency and architecture as a team, split roles, and ask the TA whether PCB fabrication comes out of the $100.
- **Order soon:** AD8318 module, nRF24L01+ module, SMA jacks (cheap, and firmware work can start before boards exist).

## Dates and grading

| Item | Due | Weight |
|---|---|---|
| Understanding Summary | Fri, Sept 18, 2026 | 15% |
| Weekly Reports (11 total) | Every Friday | 20% |
| Final Presentation | Mon, Dec 7, 2026 (time TBA) | 40% |
| Final Report (individual) | Fri, Dec 11, 2026 | 25% |

- 12 reports in total: 11 weekly plus the final report.
- Weekly reports are graded mostly on completion, technical effort, and visible progress. They can be written as a group, but each person has to be able to explain the work.
- The final report is individual and has to identify your own contribution clearly.
- The final presentation is by group: problem, approach, work done, results, challenges, conclusions.

## Meetings and communication

- Meetings: Fridays, 4:00 to 5:00 PM.
- Everything runs through one Microsoft Teams group chat (announcements, materials, meeting links, TA questions). Anyone who joins late has to add themselves and catch up on earlier posts.
- The TA answers questions on Teams all semester.

## Semester schedule

| Week | Topic |
|---|---|
| 1 | Project Overview and RF Fundamentals |
| 2 | RF Splitter, Meandering Lines, and AWR |
| 3 | Embedded Control and Phase Control |
| 4 | Antenna Design and EM Simulation |
| 5 | Optional PicoScenes/CSI Introduction |
| 6 to 9 | Update Meetings / Office Hours |
| 10 | Target Fabrication and Initial Testing |
| 11 to 14 | Integration, Testing, and Optimization |
| 15 | Final Presentation (Dec 7) |

Working backward from Dec 7, Week 10 lands around the first week of November. Plan to send PCB files out by Week 8 or 9.

## What's in this folder

```
RIDE Fall 2026/
  00 README - Start Here.md            this file
  01 Course Materials/
    Sub-6 GHz RF Beamforming - Course Document.pdf    full course document (objectives, considerations, schedule, grading)
    RIDE Fall 2026 - Kickoff Slides.pptx              kickoff slides (group breakdown, RF intro, tools)
    Smart Wi-Fi Sensing (CSI) - Project Plan.docx     three-module PicoScenes project plan
    UWB First-Path Detection - Research Proposal.pdf  one-page research proposal
  02 Project Selection/
    01 All Project Tracks Overview.md                 every track and subproject, plus mismatches between documents
    02 Amplifier vs Beamforming Comparison.md         decision write-up (Beamforming picked)
    03 Questions for Instructor.md                    open questions for the instructor and TA
    04 Team Proposal - RF Direction Finder.md         Mamadou's proposal, as agreed
    05 Proposal Review and Build Plan.md              $100 build: architecture, parts list, roles, timeline
  03 Reports/
    Understanding Summary - DRAFT.md                  due Sept 18
    Weekly Report Template.md                         copy this for each Friday report
    Weekly Reports/                                   one file per week
  04 Design and Simulation/                           AWR/ADS/HFSS/CST files, design notes
  05 Measurements/                                    VNA exports (.s2p), setup notes, photos
  06 Notes and References/
    RF Quick Reference.md                             formulas and precomputed line lengths and steering angles
  07 Presentations/
    RF Direction Finder - Intro Deck.pdf              intro presentation (PDF export)
```

## People

- Team: Ayan Basheer, Dhruv Patel, Mamadou Balde
- Dr. Ifana Mahbub, UT Dallas: co-author of the kickoff slides; the UWB proposal is addressed to her
- Nayan Saker: co-author of the kickoff slides
- Dr. Mousumi Roy, Visiting Researcher at ASU: author of the UWB proposal
- TA: on Teams (name not in the documents)

## Keeping records

The course expects ongoing documentation of design parameters, simulation settings, experimental procedures, measurement results, and technical problems. A few habits that make the final report easy:

- Name design files with the date and a version: `2026-10-02 wilkinson v3.emp`
- Export VNA data as Touchstone files (.s2p) into `05 Measurements`, with a short note on calibration type, date, cables, and reference plane.
- Write each weekly report from the template and keep a line for "my part" so the individual final report writes itself.
