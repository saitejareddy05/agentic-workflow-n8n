# Screenshot capture guide

Save PNGs in this folder with these exact names (the README links to them).

1. `01-workflow-canvas.png`: n8n canvas, zoom to fit, all nodes visible.
2. `02-webhook-input.png`: Webhook node → Output tab after `./send_test.sh happy_path`.
3. `03-classification-output.png`: Parse Classification node output (category, confidence, summary).
4. `04-draft-output.png`: Prepare Approval Package output showing `draft`.
5. `05-approval-email.png`: the approval email in your inbox (blur real addresses).
6. `06-wait-node-paused.png`: Executions list showing the run in **Waiting** state.
7. `07-reply-sent.png`: the final reply received by the test customer address.
8. `08-mongodb-log.png`: MongoDB Compass or `db.triage_log.find().pretty()`.
9. `09-stress-test-before.png`: v1 run with a bad input (error or wrong behaviour).
10. `10-stress-test-after.png`: v2 run with the same input ending at `invalid_input`.

**Before uploading:** blur API keys, passwords, SMTP credentials and personal email addresses. Use `@example.com` test addresses where possible.
