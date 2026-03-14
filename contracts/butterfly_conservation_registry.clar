;; title: butterfly_conservation_registry
;; version: 1.0.0
;; summary: Smart contract for Butterfly Conservation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var registry-owner principal tx-sender)
(define-data-var species-counter uint u0)

(define-map species
  { species-id: uint }
  {
    name: (string-ascii 100),
    status: (string-ascii 50),
    population-estimate: uint,
    habitat: (string-ascii 200),
    last-updated: uint,
    created-by: principal
  }
)

(define-map conservation-sites
  { site-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    species-ids: (list 20 uint),
    protection-level: (string-ascii 50),
    established-block: uint
  }
)

(define-map volunteer-records
  { volunteer: principal, species-id: uint }
  {
    hours-contributed: uint,
    last-activity: uint,
    observations: uint
  }
)

(define-read-only (get-species (species-id uint))
  (map-get? species { species-id: species-id })
)

(define-read-only (get-conservation-site (site-id uint))
  (map-get? conservation-sites { site-id: site-id })
)

(define-read-only (get-volunteer-contribution (volunteer principal) (species-id uint))
  (map-get? volunteer-records { volunteer: volunteer, species-id: species-id })
)

(define-public (register-species (name (string-ascii 100)) (status (string-ascii 50)) (population uint) (habitat (string-ascii 200)))
  (let
    ((new-id (+ (var-get species-counter) u1)))
    (if (is-eq tx-sender (var-get registry-owner))
      (begin
        (map-set species
          { species-id: new-id }
          {
            name: name,
            status: status,
            population-estimate: population,
            habitat: habitat,
            last-updated: burn-block-height,
            created-by: tx-sender
          }
        )
        (var-set species-counter new-id)
        (ok new-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (update-species-status (species-id uint) (new-status (string-ascii 50)) (new-population uint))
  (let
    ((species-data (map-get? species { species-id: species-id })))
    (match species-data
      species-info
      (begin
        (map-set species
          { species-id: species-id }
          {
            name: (get name species-info),
            status: new-status,
            population-estimate: new-population,
            habitat: (get habitat species-info),
            last-updated: burn-block-height,
            created-by: (get created-by species-info)
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (create-conservation-site (name (string-ascii 100)) (location (string-ascii 200)) (protection-level (string-ascii 50)))
  (let
    ((site-id (+ (var-get species-counter) u1000)))
    (map-set conservation-sites
      { site-id: site-id }
      {
        name: name,
        location: location,
        species-ids: (list),
        protection-level: protection-level,
        established-block: burn-block-height
      }
    )
    (ok site-id)
  )
)

(define-public (contribute-volunteer-hours (volunteer principal) (species-id uint) (hours uint))
  (let
    ((existing (map-get? volunteer-records { volunteer: volunteer, species-id: species-id })))
    (match existing
      record
      (begin
        (map-set volunteer-records
          { volunteer: volunteer, species-id: species-id }
          {
            hours-contributed: (+ (get hours-contributed record) hours),
            last-activity: burn-block-height,
            observations: (get observations record)
          }
        )
        (ok true)
      )
      (begin
        (map-set volunteer-records
          { volunteer: volunteer, species-id: species-id }
          {
            hours-contributed: hours,
            last-activity: burn-block-height,
            observations: u0
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (record-observation (volunteer principal) (species-id uint))
  (let
    ((record (map-get? volunteer-records { volunteer: volunteer, species-id: species-id })))
    (match record
      vol-record
      (begin
        (map-set volunteer-records
          { volunteer: volunteer, species-id: species-id }
          {
            hours-contributed: (get hours-contributed vol-record),
            last-activity: burn-block-height,
            observations: (+ (get observations vol-record) u1)
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
