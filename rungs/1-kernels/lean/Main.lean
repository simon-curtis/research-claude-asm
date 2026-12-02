import RideSpec
open RideSpec

def ints (s : String) : List Int :=
  (s.splitOn " ").filterMap fun t => if t.isEmpty then none else t.toInt?

def nats (xs : List Int) : List Nat := xs.map Int.toNat

def segsOf : List Int → List Seg
  | dh :: len :: bank :: kind :: rest => { dh, len := len.toNat, bank := bank.toNat, kind := kind.toNat } :: segsOf rest
  | _ => []

def ratingsList (r : Ratings) : List Nat :=
  [r.excitement, r.intensity, r.nausea, r.maxSpeed, r.maxDrop, r.duration, r.stallAt, r.flags]

def check (line : String) : Option String :=
  match line.toList.head?.getD ' ', ints (String.ofList (line.toList.drop 2)) with
  | 'P', [s, ret, st] =>
    let (r, x) := prngNext (UInt64.ofNat s.toNat)
    if r.toNat == ret.toNat && x.toNat == st.toNat then none else some s!"prng {s}: lean {r} {x}"
  | 'Q', [n, r] => if isqrt n.toNat == r.toNat then none else some s!"isqrt {n}: lean {isqrt n.toNat}, oracle {r}"
  | 'R', n :: rest =>
    let segs := segsOf (rest.take (4 * n.toNat))
    let expect := nats (rest.drop (4 * n.toNat))
    let got := ratingsList (rideRate segs)
    if got == expect then none else some s!"ride_rate n={n}: lean {got}, oracle {expect}"
  | _, _ => if line.isEmpty then none else some s!"unparsed line: {String.ofList (line.toList.take 60)}"

def main : IO UInt32 := do
  let stdin ← IO.getStdin
  let mut count := 0
  let mut bad := 0
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    count := count + 1
    if let some msg := check (String.ofList (line.toList.filter (· ≠ '\n'))) then
      bad := bad + 1
      if bad ≤ 10 then IO.println msg
  IO.println s!"{count} cases, {bad} disagreements between the Lean model and the C oracle"
  return if bad == 0 then 0 else 1
