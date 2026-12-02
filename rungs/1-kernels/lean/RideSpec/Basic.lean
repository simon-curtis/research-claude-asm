namespace RideSpec

def prngNext (state : UInt64) : UInt64 × UInt64 :=
  let x := state ^^^ (state >>> 12)
  let x := x ^^^ (x <<< 25)
  let x := x ^^^ (x >>> 27)
  (x * 0x2545F4914F6CDD1D, x)

def isqrt (n : Nat) : Nat := Nat.sqrt n

theorem isqrt_floor (n : Nat) : isqrt n * isqrt n ≤ n ∧ n < (isqrt n + 1) * (isqrt n + 1) :=
  ⟨Nat.sqrt_le n, Nat.lt_succ_sqrt n⟩

theorem isqrt_unique (n r : Nat) (lo : r * r ≤ n) (hi : n < (r + 1) * (r + 1)) : r = isqrt n := by
  have ⟨slo, shi⟩ := isqrt_floor n
  rcases Nat.lt_trichotomy r (isqrt n) with h | h | h
  · have : (r + 1) * (r + 1) ≤ isqrt n * isqrt n := Nat.mul_self_le_mul_self h
    omega
  · exact h
  · have : (isqrt n + 1) * (isqrt n + 1) ≤ r * r := Nat.mul_self_le_mul_self h
    omega

theorem isqrt_fits_u32 (n : Nat) (h : n < 2 ^ 64) : isqrt n < 2 ^ 32 := by
  have lo := (isqrt_floor n).1
  apply Nat.lt_of_not_le
  intro big
  have : 2 ^ 32 * 2 ^ 32 ≤ isqrt n * isqrt n := Nat.mul_self_le_mul_self big
  have : (2 : Nat) ^ 32 * 2 ^ 32 = 2 ^ 64 := by decide
  omega

structure Seg where
  dh : Int
  len : Nat
  bank : Nat
  kind : Nat
deriving Repr

structure Ratings where
  excitement : Nat
  intensity : Nat
  nausea : Nat
  maxSpeed : Nat
  maxDrop : Nat
  duration : Nat
  stallAt : Nat
  flags : Nat
deriving Repr, BEq

structure Acc where
  e : Int := 0
  exc : Nat := 0
  intensity : Nat := 0
  nausea : Nat := 0
  maxSpeed : Nat := 0
  drop : Nat := 0
  maxDrop : Nat := 0
  duration : Nat := 0
  prevV : Nat := 0

def sat32 (x : Nat) : Nat := min x 0xFFFFFFFF

def energy (e : Int) (s : Seg) : Int :=
  let bank := min s.bank 7
  let e := if s.kind = 1 then max e (400 + 8 * (s.len : Int)) else e
  let e := e - 20 * s.dh - (s.len : Int) * (2 + bank)
  let e := if s.kind = 3 then e + 64 * s.len else e
  if s.kind = 2 ∧ e > 900 then 900 else e

def advance (a : Acc) (s : Seg) (e : Int) : Acc :=
  let bank := min s.bank 7
  let v := isqrt e.toNat
  let drop := if s.dh < 0 then a.drop + s.dh.natAbs else 0
  let lat := bank * v / 4
  let vert := if v ≥ a.prevV then v - a.prevV else a.prevV - v
  { e
    exc := a.exc + v * s.len / 64 + s.dh.natAbs * v / 32
    intensity := max a.intensity (lat + 2 * vert)
    nausea := a.nausea + bank * bank * s.len / 8
    maxSpeed := max a.maxSpeed v
    drop
    maxDrop := max a.maxDrop drop
    duration := a.duration + s.len * 256 / v
    prevV := v }

/-- Runs the train from segment `i` onward; returns the final accumulator and the stall index (or the length). -/
def run : List Seg → Acc → Nat → Acc × Nat
  | [], a, i => (a, i)
  | s :: rest, a, i =>
    let e := energy a.e s
    if e ≤ 0 then (a, i) else run rest (advance a s e) (i + 1)

def rideRate (segs : List Seg) : Ratings :=
  let (a, stall) := run segs {} 0
  let completed := stall = segs.length
  { excitement := if completed then min 9999 (a.exc * 64 / (64 + a.nausea / 16)) else 0
    intensity := sat32 a.intensity
    nausea := sat32 a.nausea
    maxSpeed := sat32 a.maxSpeed
    maxDrop := sat32 a.maxDrop
    duration := sat32 a.duration
    stallAt := stall
    flags := if completed then 1 else 0 }

theorem run_stall_le (segs : List Seg) (a : Acc) (i : Nat) : (run segs a i).2 ≤ i + segs.length := by
  induction segs generalizing a i with
  | nil => simp [run]
  | cons s rest ih =>
    simp only [run]
    split
    · simp
    · have := ih (advance a s (energy a.e s)) (i + 1)
      simp only [List.length_cons]
      omega

theorem stallAt_le (segs : List Seg) : (rideRate segs).stallAt ≤ segs.length := by
  have := run_stall_le segs {} 0
  simp only [rideRate]
  omega

theorem excitement_le (segs : List Seg) : (rideRate segs).excitement ≤ 9999 := by
  simp only [rideRate]
  split <;> omega

theorem completed_iff (segs : List Seg) :
    (rideRate segs).flags = 1 ↔ (rideRate segs).stallAt = segs.length := by
  simp only [rideRate]
  split <;> simp_all

theorem stalled_scores_zero (segs : List Seg) (h : (rideRate segs).flags = 0) :
    (rideRate segs).excitement = 0 := by
  simp only [rideRate] at *
  split at h <;> simp_all

theorem fields_fit_u32 (segs : List Seg) :
    (rideRate segs).intensity < 2 ^ 32 ∧ (rideRate segs).nausea < 2 ^ 32 ∧
    (rideRate segs).maxSpeed < 2 ^ 32 ∧ (rideRate segs).maxDrop < 2 ^ 32 ∧
    (rideRate segs).duration < 2 ^ 32 := by
  simp only [rideRate, sat32]
  omega

/-- When the train moves through a segment, its speed is positive, so the duration division is well defined. -/
theorem speed_pos (e : Int) (h : ¬ e ≤ 0) : 0 < isqrt e.toNat := by
  have hi := (isqrt_floor e.toNat).2
  apply Nat.pos_of_ne_zero
  intro hz
  rw [hz] at hi
  omega

end RideSpec
