;; Education Credential DAO
;; A decentralized autonomous organization for managing educational credentials across borders
;; Features: Issue credentials, verify authenticity, manage institutions, and DAO governance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-INSTITUTION-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-PARAMETERS (err u104))
(define-constant ERR-NOT-INSTITUTION (err u105))
(define-constant ERR-EXPIRED-CREDENTIAL (err u106))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u107))
(define-constant ERR-VOTING-PERIOD-ENDED (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u110))

;; Minimum reputation required for various actions
(define-constant MIN-REPUTATION-ISSUE u50)
(define-constant MIN-REPUTATION-PROPOSE u100)
(define-constant VOTING-PERIOD u144) ;; ~1 day in blocks

;; Data Variables
(define-data-var credential-id-counter uint u0)
(define-data-var institution-id-counter uint u0)
(define-data-var proposal-id-counter uint u0)
(define-data-var dao-treasury uint u0)

;; Data Structures

;; Institution struct
(define-map institutions
  { institution-id: uint }
  {
    name: (string-ascii 100),
    country: (string-ascii 50),
    admin: principal,
    reputation: uint,
    verified: bool,
    credentials-issued: uint,
    date-registered: uint
  }
)

;; Credential struct
(define-map credentials
  { credential-id: uint }
  {
    student: principal,
    institution-id: uint,
    credential-type: (string-ascii 50), ;; "degree", "certificate", "diploma"
    field-of-study: (string-ascii 100),
    level: (string-ascii 30), ;; "bachelor", "master", "phd", "professional"
    grade: (string-ascii 10),
    issue-date: uint,
    expiry-date: (optional uint),
    verification-hash: (buff 32),
    verified: bool,
    revoked: bool
  }
)

;; Student records
(define-map student-records
  { student: principal }
  {
    total-credentials: uint,
    verified-credentials: uint,
    reputation-score: uint,
    last-activity: uint
  }
)

;; Institution admins
(define-map institution-admins
  { admin: principal }
  { institution-id: uint }
)

;; DAO Governance Proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 30), ;; "add-institution", "remove-institution", "update-parameters"
    target: (optional principal),
    new-value: (optional uint),
    votes-for: uint,
    votes-against: uint,
    voting-ends: uint,
    executed: bool,
    created-at: uint
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool } ;; true for yes, false for no
)

;; Credential verification requests
(define-map verification-requests
  { credential-id: uint }
  {
    requester: principal,
    requested-at: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; Public Functions - Institution Management

;; Register a new educational institution
(define-public (register-institution (name (string-ascii 100)) (country (string-ascii 50)))
  (let
    (
      (institution-id (+ (var-get institution-id-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len country) u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-none (map-get? institution-admins { admin: tx-sender })) ERR-ALREADY-EXISTS)
    
    ;; Create institution record
    (map-set institutions
      { institution-id: institution-id }
      {
        name: name,
        country: country,
        admin: tx-sender,
        reputation: u0,
        verified: false,
        credentials-issued: u0,
        date-registered: current-block
      }
    )
    
    ;; Set admin mapping
    (map-set institution-admins
      { admin: tx-sender }
      { institution-id: institution-id }
    )
    
    ;; Update counter
    (var-set institution-id-counter institution-id)
    
    (ok institution-id)
  )
)

;; Issue a new credential (only verified institutions)
(define-public (issue-credential
  (student principal)
  (credential-type (string-ascii 50))
  (field-of-study (string-ascii 100))
  (level (string-ascii 30))
  (grade (string-ascii 10))
  (expiry-date (optional uint))
  (verification-data (buff 32))
)
  (let
    (
      (admin-info (unwrap! (map-get? institution-admins { admin: tx-sender }) ERR-NOT-INSTITUTION))
      (institution-id (get institution-id admin-info))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND))
      (credential-id (+ (var-get credential-id-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Check if institution is verified and has sufficient reputation
    (asserts! (get verified institution) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get reputation institution) MIN-REPUTATION-ISSUE) ERR-INSUFFICIENT-REPUTATION)
    
    ;; Validate parameters
    (asserts! (> (len credential-type) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len field-of-study) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len level) u0) ERR-INVALID-PARAMETERS)
    
    ;; Create credential
    (map-set credentials
      { credential-id: credential-id }
      {
        student: student,
        institution-id: institution-id,
        credential-type: credential-type,
        field-of-study: field-of-study,
        level: level,
        grade: grade,
        issue-date: current-block,
        expiry-date: expiry-date,
        verification-hash: verification-data,
        verified: true,
        revoked: false
      }
    )
    
    ;; Update institution stats
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { credentials-issued: (+ (get credentials-issued institution) u1) })
    )
    
    ;; Update student record
    (let
      (
        (student-record (default-to
          { total-credentials: u0, verified-credentials: u0, reputation-score: u0, last-activity: u0 }
          (map-get? student-records { student: student })
        ))
      )
      (map-set student-records
        { student: student }
        {
          total-credentials: (+ (get total-credentials student-record) u1),
          verified-credentials: (+ (get verified-credentials student-record) u1),
          reputation-score: (+ (get reputation-score student-record) u10),
          last-activity: current-block
        }
      )
    )
    
    ;; Update counter
    (var-set credential-id-counter credential-id)
    
    (ok credential-id)
  )
)

;; Revoke a credential (only issuing institution)
(define-public (revoke-credential (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) ERR-CREDENTIAL-NOT-FOUND))
      (admin-info (unwrap! (map-get? institution-admins { admin: tx-sender }) ERR-NOT-INSTITUTION))
      (institution-id (get institution-id admin-info))
    )
    ;; Only issuing institution can revoke
    (asserts! (is-eq (get institution-id credential) institution-id) ERR-NOT-AUTHORIZED)
    (asserts! (not (get revoked credential)) ERR-ALREADY-EXISTS)
    
    ;; Update credential
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { revoked: true })
    )
    
    ;; Update student record
    (let
      (
        (student (get student credential))
        (student-record (unwrap! (map-get? student-records { student: student }) ERR-CREDENTIAL-NOT-FOUND))
      )
      (map-set student-records
        { student: student }
        (merge student-record {
          verified-credentials: (if (> (get verified-credentials student-record) u0) 
                                   (- (get verified-credentials student-record) u1) 
                                   u0),
          reputation-score: (if (> (get reputation-score student-record) u5) 
                               (- (get reputation-score student-record) u5) 
                               u0)
        })
      )
    )
    
    (ok true)
  )
)

;; Request credential verification
(define-public (request-verification (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) ERR-CREDENTIAL-NOT-FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (not (get revoked credential)) ERR-INVALID-PARAMETERS)
    
    ;; Check if not expired
    (match (get expiry-date credential)
      expiry (asserts! (< current-block expiry) ERR-EXPIRED-CREDENTIAL)
      true
    )
    
    ;; Create verification request
    (map-set verification-requests
      { credential-id: credential-id }
      {
        requester: tx-sender,
        requested-at: current-block,
        verified: false,
        verifier: none
      }
    )
    
    (ok true)
  )
)

;; DAO Governance Functions

;; Create a proposal (requires minimum reputation)
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 30))
  (target (optional principal))
  (new-value (optional uint))
)
  (let
    (
      (proposal-id (+ (var-get proposal-id-counter) u1))
      (current-block stacks-block-height)
      (proposer-record (default-to
        { total-credentials: u0, verified-credentials: u0, reputation-score: u0, last-activity: u0 }
        (map-get? student-records { student: tx-sender })
      ))
    )
    ;; Check minimum reputation or if contract owner
    (asserts! (or 
                (>= (get reputation-score proposer-record) MIN-REPUTATION-PROPOSE)
                (is-eq tx-sender CONTRACT-OWNER)
              ) ERR-INSUFFICIENT-REPUTATION)
    
    ;; Validate parameters
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    
    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        target: target,
        new-value: new-value,
        votes-for: u0,
        votes-against: u0,
        voting-ends: (+ current-block VOTING-PERIOD),
        executed: false,
        created-at: current-block
      }
    )
    
    ;; Update counter
    (var-set proposal-id-counter proposal-id)
    
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
      (current-block stacks-block-height)
      (voter-record (default-to
        { total-credentials: u0, verified-credentials: u0, reputation-score: u0, last-activity: u0 }
        (map-get? student-records { student: tx-sender })
      ))
    )
    ;; Check if voting period is still active
    (asserts! (< current-block (get voting-ends proposal)) ERR-VOTING-PERIOD-ENDED)
    
    ;; Check if already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    
    ;; Check minimum reputation to vote
    (asserts! (>= (get reputation-score voter-record) u10) ERR-INSUFFICIENT-REPUTATION)
    
    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote }
    )
    
    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (if vote
        (merge proposal { votes-for: (+ (get votes-for proposal) u1) })
        (merge proposal { votes-against: (+ (get votes-against proposal) u1) })
      )
    )
    
    (ok true)
  )
)

;; Execute a passed proposal (contract owner only)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
      (current-block stacks-block-height)
    )
    ;; Only contract owner can execute
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Check if voting period ended
    (asserts! (>= current-block (get voting-ends proposal)) ERR-VOTING-PERIOD-ENDED)
    
    ;; Check if not already executed
    (asserts! (not (get executed proposal)) ERR-ALREADY-EXISTS)
    
    ;; Check if proposal passed (more votes for than against)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-NOT-AUTHORIZED)
    
    ;; Mark as executed
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { executed: true })
    )
    
    ;; Execute based on proposal type
    (if (is-eq (get proposal-type proposal) "verify-institution")
      (match (get target proposal)
        institution-principal (verify-institution-internal institution-principal)
        (ok true)
      )
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get credential details
(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

;; Get institution details
(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

;; Get student record
(define-read-only (get-student-record (student principal))
  (map-get? student-records { student: student })
)

;; Verify credential authenticity
(define-read-only (verify-credential (credential-id uint))
  (match (map-get? credentials { credential-id: credential-id })
    credential
      (and
        (get verified credential)
        (not (get revoked credential))
        (match (get expiry-date credential)
          expiry (< stacks-block-height expiry)
          true
        )
      )
    false
  )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Check if user voted on proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get institution by admin
(define-read-only (get-institution-by-admin (admin principal))
  (match (map-get? institution-admins { admin: admin })
    admin-info (map-get? institutions { institution-id: (get institution-id admin-info) })
    none
  )
)

;; Get verification request
(define-read-only (get-verification-request (credential-id uint))
  (map-get? verification-requests { credential-id: credential-id })
)

;; Get DAO treasury balance
(define-read-only (get-dao-treasury)
  (var-get dao-treasury)
)

;; Get current counters
(define-read-only (get-counters)
  {
    credentials: (var-get credential-id-counter),
    institutions: (var-get institution-id-counter),
    proposals: (var-get proposal-id-counter)
  }
)

;; Private Functions

;; Internal function to verify institution
(define-private (verify-institution-internal (admin principal))
  (let
    (
      (admin-info (unwrap! (map-get? institution-admins { admin: admin }) ERR-NOT-INSTITUTION))
      (institution-id (get institution-id admin-info))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND))
    )
    ;; Update institution verification status
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { 
        verified: true, 
        reputation: (+ (get reputation institution) u100)
      })
    )
    (ok true)
  )
)

