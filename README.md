Crypto Credit Score Smart Contract

Overview

The Crypto Credit Score Smart Contract is built on the Stacks blockchain using Clarity.
It provides a decentralized system for tracking borrowing and lending activity of users and calculating a credit score based on repayment history, defaults, and lending participation.

This allows DeFi protocols, dApps, and lending platforms to reference on-chain creditworthiness without relying on centralized credit bureaus.

✨ Features

Loan Tracking: Records loans between borrowers and lenders with unique loan IDs.

Repayment Records: Updates loan and user histories when repayments are made.

Default Handling: Flags loans as defaulted and updates borrower/lender histories accordingly.

User Credit Profiles: Maintains both borrow and lend histories for every user.

Credit Score Calculation:

Rewards repayment history.

Penalizes defaults.

Adds bonuses for lending activity and transaction count.

Caps the maximum score at 850 (similar to traditional credit systems).

Read-Only Queries: Fetch user credit scores, histories, loan details, and full profiles.

🛠 Data Structures

Maps:

user-borrow-history → Borrower’s total borrowed, repaid, active loans, defaults, borrow count.

user-lend-history → Lender’s total lent, repayments received, defaults received, active loans, lend count.

loan-records → Stores loan details (borrower, lender, amount, repayment, status).

Variables:

next-loan-id → Incremental counter for loan records.

contract-owner → Stores the deployer’s principal.

🚀 Public Functions

(record-loan borrower lender amount) → Creates a new loan record and updates histories.

(record-repayment loan-id repayment-amount) → Updates repayment progress and closes loan when fully repaid.

(record-default loan-id) → Marks loan as defaulted and updates borrower/lender histories.

📊 Read-Only Functions

(get-credit-score user) → Returns calculated credit score.

(get-user-borrow-history user) → Returns borrow history tuple.

(get-user-lend-history user) → Returns lend history tuple.

(get-loan-details loan-id) → Returns loan record if exists.

(get-user-full-profile user) → Returns borrow history, lend history, and computed credit score.

📐 Credit Score Formula

The score is based on:

Repayment Ratio – Higher repayments improve score.

Defaults Penalty – Each default reduces score.

Lending Bonus – Lenders receive extra points.

Activity Bonus – Active participants gain additional points.

Cap: Maximum score is 850.

🔒 Error Codes

ERR_UNAUTHORIZED (401) → Invalid operation (e.g., updating inactive loans).

ERR_INVALID_AMOUNT (402) → Invalid loan or repayment amount.

ERR_USER_NOT_FOUND (404) → Loan or user does not exist.

✅ Example Flow

Create Loan:

(contract-call? .crypto-credit-score record-loan borrower lender u500)


Repay Loan:

(contract-call? .crypto-credit-score record-repayment u1 u200)


Mark Default:

(contract-call? .crypto-credit-score record-default u1)


Check Credit Score:

(contract-call? .crypto-credit-score get-credit-score borrower)

📄 License

This smart contract is open-sourced under the MIT License.