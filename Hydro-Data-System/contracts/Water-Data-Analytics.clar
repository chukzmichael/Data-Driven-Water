;; AquaChain: Distributed Water Quality Monitoring & Certification Platform Smart Contract
;; A decentralized blockchain infrastructure for real-time water quality data collection,
;; verification, and environmental compliance tracking through IoT sensor networks,
;; certified laboratory partnerships, and multi-tier governance protocols

;; CONTRACT OWNERSHIP & GOVERNANCE STRUCTURE

(define-data-var primary-contract-owner principal tx-sender)
(define-data-var authorized-system-admins (list 10 principal) (list))

;; CORE DATA STRUCTURES & MAPPINGS

;; Comprehensive water quality measurement records with full parameter tracking
(define-map comprehensive-water-measurements
  {
    monitoring-site-id: uint,
    data-collection-timestamp: uint
  }
  {
    ph-acidity-level: uint,                    ;; pH value * 100 (e.g., 700 = pH 7.0)
    dissolved-oxygen-content: uint,            ;; Dissolved oxygen in mg/L * 100
    water-turbidity-level: uint,               ;; Nephelometric Turbidity Units * 100
    water-temperature-celsius: uint,           ;; Temperature in Celsius * 100
    electrical-conductivity: uint,             ;; Micro-siemens per centimeter
    total-dissolved-solids-ppm: uint,          ;; Total dissolved solids in mg/L
    measurement-verified-status: bool,
    verification-authority: (optional principal)
  }
)

;; Registry of authorized IoT sensor data providers and field operators
(define-map certified-data-collection-providers principal bool)

;; Certified environmental testing laboratory directory
(define-map accredited-environmental-laboratories
  uint
  {
    laboratory-organization-name: (string-ascii 50),
    laboratory-physical-address: (string-ascii 100),
    laboratory-operational-status: bool
  }
)

;; Geographic monitoring location registry with detailed metadata
(define-map water-monitoring-site-registry
  uint
  {
    site-descriptive-name: (string-ascii 50),
    geographic-latitude-coordinate: int,       ;; Latitude * 1,000,000 for precision
    geographic-longitude-coordinate: int,      ;; Longitude * 1,000,000 for precision
    water-body-classification: (string-ascii 20),
    monitoring-site-active-status: bool
  }
)

;; AUTO-INCREMENT IDENTIFICATION COUNTERS

(define-data-var next-available-site-id uint u1)
(define-data-var next-available-laboratory-id uint u1)

;; ERROR HANDLING CONSTANTS

(define-constant ERR-UNAUTHORIZED-ACCESS-DENIED u1)
(define-constant ERR-INVALID-DATA-FORMAT-PROVIDED u2)
(define-constant ERR-REQUESTED-RECORD-NOT-FOUND u3)
(define-constant ERR-MEASUREMENT-ALREADY-VERIFIED u4)
(define-constant ERR-PARAMETER-VALUE-OUT-OF-RANGE u5)
(define-constant ERR-INVALID-FUNCTION-PARAMETERS u6)
(define-constant ERR-DUPLICATE-RECORD-EXISTS u7)
(define-constant ERR-SYSTEM-CAPACITY-LIMIT-EXCEEDED u8)

;; ENVIRONMENTAL SAFETY STANDARDS & THRESHOLDS

(define-constant safe-ph-minimum-threshold u650)                    ;; 6.5 pH minimum safe level
(define-constant safe-ph-maximum-threshold u850)                    ;; 8.5 pH maximum safe level
(define-constant minimum-dissolved-oxygen-requirement u400)         ;; 4 mg/L minimum DO for aquatic life
(define-constant maximum-safe-turbidity-level u100)                 ;; 1 NTU maximum for safe water
(define-constant maximum-safe-water-temperature u3500)              ;; 35 degrees C maximum safe temperature

;; GEOGRAPHIC COORDINATE VALIDATION BOUNDARIES

(define-constant maximum-latitude-boundary 90000000)               ;; 90.000000 degrees North
(define-constant minimum-latitude-boundary -90000000)              ;; 90.000000 degrees South
(define-constant maximum-longitude-boundary 180000000)             ;; 180.000000 degrees East
(define-constant minimum-longitude-boundary -180000000)            ;; 180.000000 degrees West

;; SYSTEM OPERATIONAL LIMITS & CONSTRAINTS

(define-constant maximum-timestamp-value u281474976710655)         ;; Maximum uint64 timestamp
(define-constant maximum-administrator-count u10)                  ;; System administrator limit
(define-constant maximum-ph-measurement-value u1400)               ;; pH 14.00 absolute maximum
(define-constant maximum-temperature-measurement u10000)           ;; 100 degrees C absolute maximum

;; INPUT VALIDATION & VERIFICATION FUNCTIONS

(define-private (validate-string-input (input-text (string-ascii 100)))
  (> (len input-text) u0)
)

(define-private (validate-water-body-classification (water-body-type (string-ascii 20)))
  (or 
    (is-eq water-body-type "river")
    (is-eq water-body-type "lake")
    (is-eq water-body-type "ocean")
    (is-eq water-body-type "reservoir")
    (is-eq water-body-type "groundwater")
    (is-eq water-body-type "stream")
    (is-eq water-body-type "wetland")
    (is-eq water-body-type "estuary")
    (is-eq water-body-type "spring")
    (is-eq water-body-type "pond")
  )
)

(define-private (validate-geographic-coordinates (latitude-value int) (longitude-value int))
  (and 
    (>= latitude-value minimum-latitude-boundary)
    (<= latitude-value maximum-latitude-boundary)
    (>= longitude-value minimum-longitude-boundary)
    (<= longitude-value maximum-longitude-boundary)
  )
)

(define-private (validate-monitoring-site-exists (site-identifier uint))
  (and 
    (> site-identifier u0)
    (< site-identifier (var-get next-available-site-id))
    (is-some (map-get? water-monitoring-site-registry site-identifier))
  )
)

(define-private (validate-timestamp-format (timestamp-value uint))
  (and 
    (> timestamp-value u0)
    (<= timestamp-value maximum-timestamp-value)
  )
)

(define-private (validate-all-measurement-parameters
                 (ph-value uint) (oxygen-value uint) (turbidity-value uint) 
                 (temperature-value uint) (conductivity-value uint) (tds-value uint))
  (and
    (and (>= ph-value u0) (<= ph-value maximum-ph-measurement-value))
    (>= oxygen-value u0)
    (>= turbidity-value u0)
    (and (>= temperature-value u0) (<= temperature-value maximum-temperature-measurement))
    (>= conductivity-value u0)
    (>= tds-value u0)
  )
)

;; AUTHORIZATION & PERMISSION MANAGEMENT

(define-read-only (check-administrator-status (user-principal principal))
  (is-some (index-of (var-get authorized-system-admins) user-principal))
)

(define-read-only (check-contract-ownership (user-principal principal))
  (is-eq user-principal (var-get primary-contract-owner))
)

(define-read-only (verify-administrative-privileges (user-principal principal))
  (or (check-contract-ownership user-principal) (check-administrator-status user-principal))
)

(define-read-only (verify-data-provider-authorization (provider-principal principal))
  (default-to false (map-get? certified-data-collection-providers provider-principal))
)

;; SYSTEM INITIALIZATION & SETUP

(define-public (initialize-monitoring-platform)
  (begin
    (asserts! (check-contract-ownership tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (ok true)
  )
)

;; ADMINISTRATOR MANAGEMENT FUNCTIONS

(define-public (grant-administrator-privileges (new-administrator-principal principal))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (is-none (index-of (var-get authorized-system-admins) new-administrator-principal)) 
              (err ERR-DUPLICATE-RECORD-EXISTS))
    
    (let ((current-admin-list (var-get authorized-system-admins)))
      (asserts! (< (len current-admin-list) maximum-administrator-count) 
                (err ERR-SYSTEM-CAPACITY-LIMIT-EXCEEDED))
      
      (let ((updated-admin-list 
              (unwrap! (as-max-len? (concat current-admin-list (list new-administrator-principal)) u10) 
                      (err ERR-SYSTEM-CAPACITY-LIMIT-EXCEEDED))))
        (var-set authorized-system-admins updated-admin-list)
        (ok true)
      )
    )
  )
)

(define-public (revoke-administrator-privileges (admin-to-remove-principal principal))
  (begin
    (asserts! (check-contract-ownership tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (is-some (index-of (var-get authorized-system-admins) admin-to-remove-principal)) 
              (err ERR-REQUESTED-RECORD-NOT-FOUND))
    
    (let ((current-admin-list (var-get authorized-system-admins))
          (admin-position-index (unwrap! (index-of current-admin-list admin-to-remove-principal)
                                        (err ERR-REQUESTED-RECORD-NOT-FOUND))))
      (if (is-eq admin-position-index u0)
        ;; Remove first administrator from list
        (if (is-eq (len current-admin-list) u1)
          (var-set authorized-system-admins (list))
          (var-set authorized-system-admins 
                   (unwrap! (slice? current-admin-list u1 (len current-admin-list))
                           (err ERR-REQUESTED-RECORD-NOT-FOUND))))
        ;; Remove administrator from middle or end of list
        (let ((admins-before-removed (unwrap! (slice? current-admin-list u0 admin-position-index) 
                                             (err ERR-REQUESTED-RECORD-NOT-FOUND)))
              (admins-after-removed (if (< (+ admin-position-index u1) (len current-admin-list))
                                      (unwrap! (slice? current-admin-list (+ admin-position-index u1) (len current-admin-list))
                                              (err ERR-REQUESTED-RECORD-NOT-FOUND))
                                      (list))))
          (var-set authorized-system-admins 
                   (unwrap! (as-max-len? (concat admins-before-removed admins-after-removed) u10)
                           (err ERR-SYSTEM-CAPACITY-LIMIT-EXCEEDED)))
        )
      )
      (ok true)
    )
  )
)

;; DATA PROVIDER CERTIFICATION MANAGEMENT

(define-public (certify-data-collection-provider (provider-address-principal principal))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (not (verify-data-provider-authorization provider-address-principal)) (err ERR-DUPLICATE-RECORD-EXISTS))
    
    (map-set certified-data-collection-providers provider-address-principal true)
    (ok true)
  )
)

(define-public (decertify-data-collection-provider (provider-address-principal principal))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (verify-data-provider-authorization provider-address-principal) (err ERR-REQUESTED-RECORD-NOT-FOUND))
    
    (map-set certified-data-collection-providers provider-address-principal false)
    (ok true)
  )
)

;; ENVIRONMENTAL LABORATORY MANAGEMENT

(define-public (register-environmental-testing-laboratory 
                (laboratory-name (string-ascii 50)) 
                (laboratory-address (string-ascii 100)))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (validate-string-input laboratory-name) (err ERR-INVALID-FUNCTION-PARAMETERS))
    (asserts! (validate-string-input laboratory-address) (err ERR-INVALID-FUNCTION-PARAMETERS))
    
    (let ((new-laboratory-id (var-get next-available-laboratory-id)))
      (map-set accredited-environmental-laboratories 
               new-laboratory-id 
               {
                 laboratory-organization-name: laboratory-name,
                 laboratory-physical-address: laboratory-address,
                 laboratory-operational-status: true
               })
      (var-set next-available-laboratory-id (+ new-laboratory-id u1))
      (ok new-laboratory-id)
    )
  )
)

(define-public (suspend-environmental-testing-laboratory (laboratory-id uint))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    
    (let ((laboratory-record (map-get? accredited-environmental-laboratories laboratory-id)))
      (asserts! (is-some laboratory-record) (err ERR-REQUESTED-RECORD-NOT-FOUND))
      
      (map-set accredited-environmental-laboratories 
               laboratory-id 
               (merge (unwrap! laboratory-record (err ERR-REQUESTED-RECORD-NOT-FOUND))
                      { laboratory-operational-status: false }))
      (ok true)
    )
  )
)

;; MONITORING SITE REGISTRATION & MANAGEMENT

(define-public (establish-water-monitoring-site 
                (site-name (string-ascii 50)) 
                (latitude-coordinate int) 
                (longitude-coordinate int) 
                (water-body-type (string-ascii 20)))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (validate-string-input site-name) (err ERR-INVALID-FUNCTION-PARAMETERS))
    (asserts! (validate-geographic-coordinates latitude-coordinate longitude-coordinate) (err ERR-PARAMETER-VALUE-OUT-OF-RANGE))
    (asserts! (validate-water-body-classification water-body-type) (err ERR-INVALID-FUNCTION-PARAMETERS))
    
    (let ((new-site-identifier (var-get next-available-site-id)))
      (map-set water-monitoring-site-registry 
               new-site-identifier 
               {
                 site-descriptive-name: site-name,
                 geographic-latitude-coordinate: latitude-coordinate,
                 geographic-longitude-coordinate: longitude-coordinate,
                 water-body-classification: water-body-type,
                 monitoring-site-active-status: true
               })
      (var-set next-available-site-id (+ new-site-identifier u1))
      (ok new-site-identifier)
    )
  )
)

(define-public (deactivate-water-monitoring-site (site-identifier uint))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    
    (let ((site-record (map-get? water-monitoring-site-registry site-identifier)))
      (asserts! (is-some site-record) (err ERR-REQUESTED-RECORD-NOT-FOUND))
      
      (map-set water-monitoring-site-registry 
               site-identifier 
               (merge (unwrap! site-record (err ERR-REQUESTED-RECORD-NOT-FOUND))
                      { monitoring-site-active-status: false }))
      (ok true)
    )
  )
)

;; WATER QUALITY DATA COLLECTION & STORAGE

(define-public (record-comprehensive-water-quality-measurements
                (monitoring-site-id uint)
                (collection-timestamp uint)
                (ph-level-measurement uint)
                (dissolved-oxygen-measurement uint)
                (turbidity-measurement uint)
                (temperature-measurement uint)
                (conductivity-measurement uint)
                (dissolved-solids-measurement uint))
  (begin
    (asserts! (verify-data-provider-authorization tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (validate-monitoring-site-exists monitoring-site-id) (err ERR-REQUESTED-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-format collection-timestamp) (err ERR-INVALID-DATA-FORMAT-PROVIDED))
    (asserts! (validate-all-measurement-parameters 
               ph-level-measurement dissolved-oxygen-measurement turbidity-measurement 
               temperature-measurement conductivity-measurement dissolved-solids-measurement) 
              (err ERR-INVALID-DATA-FORMAT-PROVIDED))
    
    (let ((measurement-record-key { monitoring-site-id: monitoring-site-id, data-collection-timestamp: collection-timestamp }))
      (asserts! (is-none (map-get? comprehensive-water-measurements measurement-record-key))
                (err ERR-DUPLICATE-RECORD-EXISTS))
      
      (map-set comprehensive-water-measurements
               measurement-record-key
               {
                 ph-acidity-level: ph-level-measurement,
                 dissolved-oxygen-content: dissolved-oxygen-measurement,
                 water-turbidity-level: turbidity-measurement,
                 water-temperature-celsius: temperature-measurement,
                 electrical-conductivity: conductivity-measurement,
                 total-dissolved-solids-ppm: dissolved-solids-measurement,
                 measurement-verified-status: false,
                 verification-authority: none
               })
      (ok true)
    )
  )
)

;; MEASUREMENT VERIFICATION & QUALITY ASSURANCE

(define-public (verify-water-quality-measurement (monitoring-site-id uint) (collection-timestamp uint))
  (begin
    (asserts! (verify-administrative-privileges tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (validate-monitoring-site-exists monitoring-site-id) (err ERR-REQUESTED-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-format collection-timestamp) (err ERR-INVALID-DATA-FORMAT-PROVIDED))
    
    (let ((measurement-record-key { monitoring-site-id: monitoring-site-id, data-collection-timestamp: collection-timestamp }))
      (let ((existing-measurement-data (map-get? comprehensive-water-measurements measurement-record-key)))
        (asserts! (is-some existing-measurement-data) (err ERR-REQUESTED-RECORD-NOT-FOUND))
        
        (let ((measurement-details (unwrap! existing-measurement-data (err ERR-REQUESTED-RECORD-NOT-FOUND))))
          (asserts! (not (get measurement-verified-status measurement-details)) (err ERR-MEASUREMENT-ALREADY-VERIFIED))
          
          (map-set comprehensive-water-measurements
                   measurement-record-key
                   (merge measurement-details
                          {
                            measurement-verified-status: true,
                            verification-authority: (some tx-sender)
                          }))
          (ok true)
        )
      )
    )
  )
)

(define-public (revoke-measurement-verification (monitoring-site-id uint) (collection-timestamp uint))
  (begin
    (asserts! (check-contract-ownership tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (validate-monitoring-site-exists monitoring-site-id) (err ERR-REQUESTED-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-format collection-timestamp) (err ERR-INVALID-DATA-FORMAT-PROVIDED))
    
    (let ((measurement-record-key { monitoring-site-id: monitoring-site-id, data-collection-timestamp: collection-timestamp }))
      (let ((existing-measurement-data (map-get? comprehensive-water-measurements measurement-record-key)))
        (asserts! (is-some existing-measurement-data) (err ERR-REQUESTED-RECORD-NOT-FOUND))
        
        (let ((measurement-details (unwrap! existing-measurement-data (err ERR-REQUESTED-RECORD-NOT-FOUND))))
          (asserts! (get measurement-verified-status measurement-details) (err ERR-REQUESTED-RECORD-NOT-FOUND))
          
          (map-set comprehensive-water-measurements
                   measurement-record-key
                   (merge measurement-details
                          {
                            measurement-verified-status: false,
                            verification-authority: none
                          }))
          (ok true)
        )
      )
    )
  )
)

;; DATA RETRIEVAL & QUERY FUNCTIONS

(define-read-only (retrieve-water-quality-measurement (monitoring-site-id uint) (collection-timestamp uint))
  (map-get? comprehensive-water-measurements { monitoring-site-id: monitoring-site-id, data-collection-timestamp: collection-timestamp })
)

(define-read-only (retrieve-monitoring-site-information (site-identifier uint))
  (map-get? water-monitoring-site-registry site-identifier)
)

(define-read-only (retrieve-laboratory-information (laboratory-id uint))
  (map-get? accredited-environmental-laboratories laboratory-id)
)

(define-read-only (get-all-system-administrators)
  (var-get authorized-system-admins)
)

(define-read-only (get-primary-contract-owner)
  (var-get primary-contract-owner)
)

;; ENVIRONMENTAL SAFETY ASSESSMENT & COMPLIANCE

(define-read-only (assess-comprehensive-water-safety (monitoring-site-id uint) (collection-timestamp uint))
  (let ((measurement-data (retrieve-water-quality-measurement monitoring-site-id collection-timestamp)))
    (if (is-some measurement-data)
      (let ((quality-parameters (unwrap-panic measurement-data)))
        (and 
          (get measurement-verified-status quality-parameters)
          (>= (get ph-acidity-level quality-parameters) safe-ph-minimum-threshold)
          (<= (get ph-acidity-level quality-parameters) safe-ph-maximum-threshold)
          (>= (get dissolved-oxygen-content quality-parameters) minimum-dissolved-oxygen-requirement)
          (<= (get water-turbidity-level quality-parameters) maximum-safe-turbidity-level)
          (<= (get water-temperature-celsius quality-parameters) maximum-safe-water-temperature)
        )
      )
      false
    )
  )
)

(define-read-only (generate-detailed-safety-compliance-report (monitoring-site-id uint) (collection-timestamp uint))
  (let ((measurement-data (retrieve-water-quality-measurement monitoring-site-id collection-timestamp)))
    (if (is-some measurement-data)
      (let ((quality-parameters (unwrap-panic measurement-data)))
        (ok {
          ph-level-within-safe-range: (and (>= (get ph-acidity-level quality-parameters) safe-ph-minimum-threshold) 
                                          (<= (get ph-acidity-level quality-parameters) safe-ph-maximum-threshold)),
          dissolved-oxygen-adequate: (>= (get dissolved-oxygen-content quality-parameters) minimum-dissolved-oxygen-requirement),
          turbidity-within-limits: (<= (get water-turbidity-level quality-parameters) maximum-safe-turbidity-level),
          temperature-within-safe-range: (<= (get water-temperature-celsius quality-parameters) maximum-safe-water-temperature),
          measurement-officially-verified: (get measurement-verified-status quality-parameters),
          overall-water-quality-safe: (assess-comprehensive-water-safety monitoring-site-id collection-timestamp)
        })
      )
      (err ERR-REQUESTED-RECORD-NOT-FOUND)
    )
  )
)

;; PLATFORM ANALYTICS & REPORTING

(define-read-only (generate-comprehensive-platform-statistics)
  (ok {
    total-active-monitoring-sites: (- (var-get next-available-site-id) u1),
    total-registered-laboratories: (- (var-get next-available-laboratory-id) u1),
    current-administrator-count: (len (var-get authorized-system-admins)),
    platform-primary-owner: (var-get primary-contract-owner)
  })
)

;; OWNERSHIP TRANSFER & GOVERNANCE

(define-public (transfer-primary-contract-ownership (new-owner-principal principal))
  (begin
    (asserts! (check-contract-ownership tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (not (is-eq new-owner-principal (var-get primary-contract-owner))) (err ERR-INVALID-FUNCTION-PARAMETERS))
    
    (var-set primary-contract-owner new-owner-principal)
    (ok true)
  )
)

(define-public (renounce-contract-ownership-completely)
  (begin
    (asserts! (check-contract-ownership tx-sender) (err ERR-UNAUTHORIZED-ACCESS-DENIED))
    (asserts! (> (len (var-get authorized-system-admins)) u0) (err ERR-INVALID-FUNCTION-PARAMETERS))
    
    ;; Transfer ownership to the first available administrator
    (var-set primary-contract-owner (unwrap! (element-at (var-get authorized-system-admins) u0) 
                                            (err ERR-REQUESTED-RECORD-NOT-FOUND)))
    (ok true)
  )
)