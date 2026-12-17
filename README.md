# Cloudnest Software — Product Feature Request Tracking

Cloudnest helps a SaaS product team decide which customer requests to build next. Support staff link feedback to a feature and a Salesforce Contact. Product leads compare demand across companies, review effort, and submit roadmap proposals for approval.

## How prioritization works

Each contact can support a feature once. A blocker contributes 5 points, a productivity improvement 3, and a convenience request 1. The priority board divides total impact by estimated effort. A separate nightly count shows how many distinct customer accounts are represented.

## Explore the project

- [Apex classes](force-app/main/default/classes) and [triggers](force-app/main/default/triggers)
- [Lightning priority board](force-app/main/default/lwc/cloudnestBoard) and [Salesforce flows](force-app/main/default/flows)
- [Implementation checks and access matrix](A-E-checks.md)
- [Data model](Cloudnest-ERD.svg) and [Apex class diagram](Cloudnest-UML.svg)
- [Apex test results](test-results.json) and [deployment checks](verification.json)

## Run in Developer Edition

Use Salesforce CLI and PowerShell from the project root. Sign in to a Developer Edition org intended for this project.

~~~powershell
sf org login web --alias CloudnestDE
.\scripts\deploy.ps1 -Target CloudnestDE
~~~

The deployment script checks the org edition, deploys the source and runs the Apex tests. If the nightly job is already scheduled, the script runs verification only unless you specify components with the Metadata parameter.

Use the optional Seed switch to load fictional data and schedule the company count. The separate DemoUsers switch creates three active test users and consumes available licenses. Keep email subscriptions disabled for demo records.

In Salesforce, open **App Launcher → Cloudnest Software → Priority Board**. Select a feature and use **Register Request** to record feedback.

## Test

~~~powershell
sf apex run test --tests CNTrackerTest --target-org CloudnestDE --code-coverage --result-format human --wait 15
~~~

The recorded run passed 11 tests, including a 200-record update, approval and rejection, duplicate prevention, and restricted-user access.
