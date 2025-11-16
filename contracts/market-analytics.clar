
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u1001))
(define-constant ERR-INVALID-PROPERTY (err u1002))
(define-constant ERR-INVALID-VALUE (err u1003))
(define-constant ERR-MARKET-EXISTS (err u1004))

(define-map markets
  { market-id: uint }
  {
    market-name: (string-ascii 64),
    region: (string-ascii 32),
    avg-price: uint,
    properties-count: uint,
    price-trend: int,
    last-updated: uint,
    active: bool
  }
)

(define-map properties
  { property-id: uint, market-id: uint }
  {
    address: (string-ascii 128),
    price: uint,
    sqft: uint,
    yield-percentage: uint,
    investment-grade: (string-ascii 16),
    listed-at: uint
  }
)

(define-map predictions
  { prediction-id: uint }
  {
    market-id: uint,
    predicted-price: uint,
    confidence-level: uint,
    prediction-date: uint,
    forecast-horizon-months: uint
  }
)

(define-data-var next-market-id uint u0)
(define-data-var next-property-id uint u0)
(define-data-var next-prediction-id uint u0)

(define-public (register-market (market-name (string-ascii 64)) (region (string-ascii 32)) (initial-avg-price uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (> initial-avg-price u0) ERR-INVALID-VALUE)
    
    (let ((market-id (var-get next-market-id)))
      (map-set markets
        { market-id: market-id }
        {
          market-name: market-name,
          region: region,
          avg-price: initial-avg-price,
          properties-count: u0,
          price-trend: 0,
          last-updated: burn-block-height,
          active: true
        }
      )
      (var-set next-market-id (+ market-id u1))
      (ok market-id)
    )
  )
)

(define-public (add-property (market-id uint) (address (string-ascii 128)) (price uint) (sqft uint) (yield-pct uint) (grade (string-ascii 16)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (> price u0) ERR-INVALID-VALUE)
    (asserts! (> sqft u0) ERR-INVALID-VALUE)
    (asserts! (is-some (map-get? markets { market-id: market-id })) ERR-INVALID-PROPERTY)
    
    (let ((property-id (var-get next-property-id)))
      (map-set properties
        { property-id: property-id, market-id: market-id }
        {
          address: address,
          price: price,
          sqft: sqft,
          yield-percentage: yield-pct,
          investment-grade: grade,
          listed-at: burn-block-height
        }
      )
      (var-set next-property-id (+ property-id u1))
      (ok property-id)
    )
  )
)

(define-public (update-market-metrics (market-id uint) (new-avg-price uint) (price-trend int) (new-count uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (> new-avg-price u0) ERR-INVALID-VALUE)
    (asserts! (is-some (map-get? markets { market-id: market-id })) ERR-INVALID-PROPERTY)
    
    (map-set markets
      { market-id: market-id }
      (merge (unwrap! (map-get? markets { market-id: market-id }) ERR-INVALID-PROPERTY)
        {
          avg-price: new-avg-price,
          price-trend: price-trend,
          properties-count: new-count,
          last-updated: burn-block-height
        }
      )
    )
    (ok true)
  )
)

(define-public (add-prediction (market-id uint) (predicted-price uint) (confidence uint) (forecast-months uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (> predicted-price u0) ERR-INVALID-VALUE)
    (asserts! (<= confidence u100) ERR-INVALID-VALUE)
    (asserts! (is-some (map-get? markets { market-id: market-id })) ERR-INVALID-PROPERTY)
    
    (let ((prediction-id (var-get next-prediction-id)))
      (map-set predictions
        { prediction-id: prediction-id }
        {
          market-id: market-id,
          predicted-price: predicted-price,
          confidence-level: confidence,
          prediction-date: burn-block-height,
          forecast-horizon-months: forecast-months
        }
      )
      (var-set next-prediction-id (+ prediction-id u1))
      (ok prediction-id)
    )
  )
)

(define-read-only (get-market (market-id uint))
  (map-get? markets { market-id: market-id })
)

(define-read-only (get-property (property-id uint) (market-id uint))
  (map-get? properties { property-id: property-id, market-id: market-id })
)

(define-read-only (get-prediction (prediction-id uint))
  (map-get? predictions { prediction-id: prediction-id })
)

(define-read-only (get-market-count)
  (var-get next-market-id)
)

(define-read-only (get-property-count)
  (var-get next-property-id)
)

(define-read-only (get-prediction-count)
  (var-get next-prediction-id)
)

