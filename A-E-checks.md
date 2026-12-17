# Cloudnest | A-E implementation evidence

## A. Relationships

See Cloudnest-ERD.svg. A feature is the master so Salesforce can roll up demand and impact and apply the same record access to its requests. The required Contact lookup preserves the customer relationship without making feature ownership depend on a contact. The junction record holds the customer's reason, impact and opt-in. Reparenting allows triage to regroup feedback. A unique feature-contact key prevents double counting. Inactive contacts are excluded from new lookups. A zero-request feature has zero priority. Contacts without an account still contribute demand but add no companies.

## B. Configuration and repeat import

Open Cloudnest Software, then Priority Board. Open a feature to see the stage path and the Register Request action. Two record types distinguish new capabilities from improvements. Recent records are available from the utility bar. The daily escalation assigns overdue review work to Cloudnest Triage. The scheduled path targets New features on their review date.

Salesforce Bulk API 2.0 processed scripts/features.csv twice using Match_Key__c. Both runs updated six rows, with zero failures and six distinct features remaining. The active matching rule compares title and area. The unique key also normalizes case and spaces. See verification.json for job IDs, live access checks, application data and storage limits. Bulk API was used directly rather than the graphical import tools.

## C. Access matrix

| Persona | License and profile | Grants | Feature records | Internal notes | Requests |
| --- | --- | --- | --- | --- | --- |
| Administrator | Salesforce, System Administrator | CN_Product | Administration and data loading | Visible | Full administration |
| Lead | Salesforce, Minimum Access | CN_Product_Team and CN_Leads | Read 6, edit 6 | Visible | Create, read, edit |
| Support | Salesforce Platform, Cloudnest Platform | CN_Support | Read 6, edit 0 | Hidden | Create, read, edit |
| Observer | Salesforce Platform, Cloudnest Platform | No Cloudnest grants | Read 0, edit 0 | Hidden | No access |

Features default to public read only for users with object access. The lead group receives edit access on open work. Customer requests inherit the parent record visibility. The platformIntake test inserts a request in user mode and checks that the stage change is denied. hierarchyAndManualSharing proves upward access, a peer denial and a manual edit share on a declined feature. The repair bypass is a separate permission set with no demo assignment. History tracks stage, review date, effort, escalation, impact and other decision fields. The three test users use reserved example.invalid addresses. No passwords are distributed.

## D. Decisions and follow-up

Use Review for a proposal with at least one request. The owner submits it and chooses the approver. A pending record is editable by administrators only. Approval sets Planned and rejection returns it to New. Building requires Planned. Released requires Building and a public note. Declined requires a public note. Approval and rejection were both tested. The deadline flow uses the configured review window. CN_Reminder creates a follow-up task and CN_Escalate queues overdue reviews once per review cycle. Faults are recorded on the feature. The intake screen checks the business reason and handles a failed save. The deployment tests update 200 features in one transaction.

## E. Apex and runtime checks

See Cloudnest-UML.svg. CNTracker batches contact checks, guards repeat notifications and enqueues one job for the 200-row test. CN_Config__mdt controls the review window, notification switch and nightly scope of 100. CN_Switch__c can pause status emails during imports. CNUpdates rechecks stage, opt-in, email opt-out and inactive status before sending. It queries 11 rows to process ten per job with a continuation. Salesforce daily email and queue depth limits still apply.

The nightly batch uses one aggregate query per scope, updates only changed company counts and publishes CN_Reach__e after commit. Each batch execution gets separate governor limits. A smaller scope bounds heap and DML work while increasing the number of executions. Synchronous triggers share limits with flows and roll-ups, so queries and DML are grouped outside loops. The authenticated GET endpoint /services/apexrest/cloudnest/v1/demand returns up to 200 ranked records with user-mode field checks. No external service or API key is needed.

## Evidence still to capture for the submission

Capture Schema Builder, Storage Usage, the restricted-user Login As session, configuration screenshots and test screenshots in the documentation phase. The live checks use the org API and isolated Apex users. No external email was sent. Scheduler registration and the immediate batch were verified separately from future timed execution.
