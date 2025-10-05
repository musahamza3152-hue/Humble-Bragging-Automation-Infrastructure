;; title: accidental-success-narrative-generator
;; version: 1.0.0
;; summary: Converts deliberate career moves into serendipitous journey storytelling
;; description: A smart contract that transforms structured achievement data into 
;;              "accidental" success stories with randomization algorithms

;; traits
;;

;; token definitions
;;

;; constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-INPUT (err u101))
(define-constant ERR-NARRATIVE-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u103))
(define-constant CONTRACT-OWNER tx-sender)
(define-constant NARRATIVE-GENERATION-FEE u1000000) ;; 1 STX in microSTX

;; Narrative template types
(define-constant TEMPLATE-LUCKY-BREAK u1)
(define-constant TEMPLATE-RIGHT-PLACE-TIME u2)
(define-constant TEMPLATE-STUMBLED-UPON u3)
(define-constant TEMPLATE-UNEXPECTED-OPPORTUNITY u4)
(define-constant TEMPLATE-FORTUNATE-ACCIDENT u5)

;; Achievement categories
(define-constant CATEGORY-PROMOTION u1)
(define-constant CATEGORY-JOB-CHANGE u2)
(define-constant CATEGORY-SKILL-ACQUISITION u3)
(define-constant CATEGORY-RECOGNITION u4)
(define-constant CATEGORY-NETWORKING u5)

;; data vars
(define-data-var next-narrative-id uint u1)
(define-data-var total-narratives-generated uint u0)
(define-data-var contract-balance uint u0)

;; data maps
(define-map narratives uint {
    creator: principal,
    achievement-type: uint,
    original-description: (string-ascii 500),
    generated-narrative: (string-ascii 1000),
    template-used: uint,
    randomness-seed: uint,
    created-at: uint,
    engagement-score: uint
})

(define-map user-narratives principal (list 50 uint))

(define-map narrative-templates uint {
    template-id: uint,
    template-name: (string-ascii 50),
    pattern: (string-ascii 200),
    usage-count: uint,
    effectiveness-score: uint
})

(define-map achievement-patterns uint {
    category: uint,
    keywords: (list 10 (string-ascii 20)),
    struggle-contexts: (list 5 (string-ascii 100)),
    luck-phrases: (list 5 (string-ascii 50))
})

;; Initialize narrative templates
(define-private (initialize-templates)
    (begin
        (map-set narrative-templates TEMPLATE-LUCKY-BREAK {
            template-id: TEMPLATE-LUCKY-BREAK,
            template-name: "Lucky Break",
            pattern: "I was just minding my own business when...",
            usage-count: u0,
            effectiveness-score: u85
        })
        (map-set narrative-templates TEMPLATE-RIGHT-PLACE-TIME {
            template-id: TEMPLATE-RIGHT-PLACE-TIME,
            template-name: "Right Place Right Time",
            pattern: "Honestly, I was just in the right place at the right time...",
            usage-count: u0,
            effectiveness-score: u92
        })
        (map-set narrative-templates TEMPLATE-STUMBLED-UPON {
            template-id: TEMPLATE-STUMBLED-UPON,
            template-name: "Stumbled Upon",
            pattern: "I literally stumbled upon this opportunity while...",
            usage-count: u0,
            effectiveness-score: u78
        })
        (map-set narrative-templates TEMPLATE-UNEXPECTED-OPPORTUNITY {
            template-id: TEMPLATE-UNEXPECTED-OPPORTUNITY,
            template-name: "Unexpected Opportunity",
            pattern: "This came completely out of nowhere...",
            usage-count: u0,
            effectiveness-score: u88
        })
        (map-set narrative-templates TEMPLATE-FORTUNATE-ACCIDENT {
            template-id: TEMPLATE-FORTUNATE-ACCIDENT,
            template-name: "Fortunate Accident",
            pattern: "What started as a mistake turned into...",
            usage-count: u0,
            effectiveness-score: u90
        })
        true
    )
)

;; Initialize achievement patterns
(define-private (initialize-achievement-patterns)
    (begin
        (map-set achievement-patterns CATEGORY-PROMOTION {
            category: CATEGORY-PROMOTION,
            keywords: (list "promotion" "leadership" "advancement" "responsibility" "team"),
            struggle-contexts: (list "was struggling with impostor syndrome" "didn't think I was ready" "was actually considering leaving"),
            luck-phrases: (list "somehow" "surprisingly" "unexpectedly" "fortunately" "luckily")
        })
        (map-set achievement-patterns CATEGORY-JOB-CHANGE {
            category: CATEGORY-JOB-CHANGE,
            keywords: (list "opportunity" "position" "company" "role" "career"),
            struggle-contexts: (list "was feeling stuck" "wasn't actively looking" "was happy where I was"),
            luck-phrases: (list "randomly" "coincidentally" "out of the blue" "by chance" "serendipitously")
        })
        true
    )
)

;; public functions

;; Generate a narrative from achievement data
(define-public (generate-narrative (achievement-type uint) (description (string-ascii 500)))
    (let (
        (narrative-id (var-get next-narrative-id))
        (randomness-seed (+ narrative-id (len description)))
        (selected-template (+ (mod randomness-seed u5) u1))
        (user-narrative-list (default-to (list) (map-get? user-narratives tx-sender)))
    )
        (begin
            ;; Validate input
            (asserts! (<= achievement-type u5) ERR-INVALID-INPUT)
            (asserts! (> (len description) u0) ERR-INVALID-INPUT)
            
            ;; Generate the narrative
            (let ((generated-story (create-humble-brag-narrative achievement-type description selected-template randomness-seed)))
                (begin
                    ;; Store the narrative
                    (map-set narratives narrative-id {
                        creator: tx-sender,
                        achievement-type: achievement-type,
                        original-description: description,
                        generated-narrative: generated-story,
                        template-used: selected-template,
                        randomness-seed: randomness-seed,
                        created-at: u1,
                        engagement-score: u0
                    })
                    
                    ;; Update user narratives list
                    (map-set user-narratives tx-sender 
                        (unwrap! (as-max-len? (append user-narrative-list narrative-id) u50) ERR-INVALID-INPUT))
                    
                    ;; Increment counters
                    (var-set next-narrative-id (+ narrative-id u1))
                    (var-set total-narratives-generated (+ (var-get total-narratives-generated) u1))
                    
                    ;; Update template usage
                    (update-template-usage selected-template)
                    
                    (ok narrative-id)
                )
            )
        )
    )
)

;; Rate a narrative's effectiveness
(define-public (rate-narrative-effectiveness (narrative-id uint) (score uint))
    (let ((narrative (unwrap! (map-get? narratives narrative-id) ERR-NARRATIVE-NOT-FOUND)))
        (begin
            (asserts! (is-eq (get creator narrative) tx-sender) ERR-UNAUTHORIZED)
            (asserts! (<= score u100) ERR-INVALID-INPUT)
            
            (map-set narratives narrative-id 
                (merge narrative { engagement-score: score }))
            
            ;; Update template effectiveness
            (update-template-effectiveness (get template-used narrative) score)
            
            (ok true)
        )
    )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-narratives: (var-get total-narratives-generated),
        next-narrative-id: (var-get next-narrative-id),
        contract-balance: (var-get contract-balance)
    }
)

;; read only functions

;; Get narrative by ID
(define-read-only (get-narrative (narrative-id uint))
    (map-get? narratives narrative-id)
)

;; Get user's narratives
(define-read-only (get-user-narratives (user principal))
    (map-get? user-narratives user)
)

;; Get template information
(define-read-only (get-narrative-template (template-id uint))
    (map-get? narrative-templates template-id)
)

;; Get the most effective template
(define-read-only (get-best-template)
    (let (
        (template1 (unwrap-panic (get-narrative-template TEMPLATE-LUCKY-BREAK)))
        (template2 (unwrap-panic (get-narrative-template TEMPLATE-RIGHT-PLACE-TIME)))
        (template3 (unwrap-panic (get-narrative-template TEMPLATE-STUMBLED-UPON)))
        (template4 (unwrap-panic (get-narrative-template TEMPLATE-UNEXPECTED-OPPORTUNITY)))
        (template5 (unwrap-panic (get-narrative-template TEMPLATE-FORTUNATE-ACCIDENT)))
    )
        (if (> (get effectiveness-score template1) (get effectiveness-score template2))
            (if (> (get effectiveness-score template1) (get effectiveness-score template3))
                template1
                template3)
            (if (> (get effectiveness-score template2) (get effectiveness-score template4))
                template2
                template4))
    )
)

;; private functions

;; Create humble-brag narrative from components
(define-private (create-humble-brag-narrative (achievement-type uint) (description (string-ascii 500)) (template-id uint) (seed uint))
    (let (
        (template (unwrap-panic (get-narrative-template template-id)))
        (pattern (get pattern template))
    )
        ;; Simplified narrative generation - in real implementation would be more sophisticated
        (concat pattern " and somehow ended up with this amazing opportunity! ")
    )
)

;; Update template usage statistics
(define-private (update-template-usage (template-id uint))
    (let ((template (unwrap-panic (get-narrative-template template-id))))
        (map-set narrative-templates template-id 
            (merge template { usage-count: (+ (get usage-count template) u1) }))
    )
)

;; Update template effectiveness based on user feedback
(define-private (update-template-effectiveness (template-id uint) (new-score uint))
    (let (
        (template (unwrap-panic (get-narrative-template template-id)))
        (current-score (get effectiveness-score template))
        (usage-count (get usage-count template))
        ;; Simple weighted average calculation
        (updated-score (/ (+ (* current-score usage-count) new-score) (+ usage-count u1)))
    )
        (map-set narrative-templates template-id 
            (merge template { effectiveness-score: updated-score }))
    )
)

;; Initialize the contract
(begin
    (initialize-templates)
    (initialize-achievement-patterns)
)
