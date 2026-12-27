# Stress-test log (fill in with your real runs)

| # | Input | Version | What happened | Status |
|---|---|---|---|---|
| 1 | edge_missing_email | v1 (no validation) | _describe what you saw_ | ❌ |
| 2 | edge_empty_body | v1 | _..._ | ❌ |
| 3 | edge_missing_email | v2 (validation) | stopped at Input Valid?, logged `invalid_input` | ✅ |
| 4 | edge_empty_body | v2 | logged `invalid_input` | ✅ |
| 5 | edge_malformed_email | v2 | logged `invalid_input` | ✅ |
| 6 | edge_ambiguous | v2 | low confidence → `escalated` | ✅ |
| 7 | billing_low_autonomy | v2 | category gate → `escalated` | ✅ |
| 8 | happy_path (click Reject) | v2 | logged `rejected_by_human`, nothing sent | ✅ |
| 9 | happy_path (click Approve) | v2 | reply sent, logged `sent` | ✅ |
