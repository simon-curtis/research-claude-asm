---------------------------- MODULE Park ----------------------------
(* The ride, queue and guest-location protocol of the park simulation. *)
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Guests, Rides, Cap, QMax

VARIABLES loc, rstate, queue, riders
vars == <<loc, rstate, queue, riders>>

RideStates == {"idle", "loading", "running", "unloading"}
Out == <<"out", 0>>
Walk == <<"walk", 0>>
Away == <<"leaving", 0>>
Locs == {Out, Walk, Away} \cup ({"queue", "ride"} \X Rides)

TypeOK ==
    /\ loc \in [Guests -> Locs]
    /\ rstate \in [Rides -> RideStates]
    /\ \A r \in Rides : queue[r] \in Seq(Guests) /\ riders[r] \in Seq(Guests)

Init ==
    /\ loc = [g \in Guests |-> Out]
    /\ rstate = [r \in Rides |-> "idle"]
    /\ queue = [r \in Rides |-> <<>>]
    /\ riders = [r \in Rides |-> <<>>]

Spawn(g) ==
    /\ loc[g] = Out
    /\ loc' = [loc EXCEPT ![g] = Walk]
    /\ UNCHANGED <<rstate, queue, riders>>

Leaving(g) ==
    /\ loc[g] = Walk
    /\ loc' = [loc EXCEPT ![g] = Away]
    /\ UNCHANGED <<rstate, queue, riders>>

Exit(g) ==
    /\ loc[g] = Away
    /\ loc' = [loc EXCEPT ![g] = Out]
    /\ UNCHANGED <<rstate, queue, riders>>

Join(g, r) ==
    /\ loc[g] = Walk
    /\ Len(queue[r]) < QMax
    /\ queue' = [queue EXCEPT ![r] = Append(@, g)]
    /\ loc' = [loc EXCEPT ![g] = <<"queue", r>>]
    /\ UNCHANGED <<rstate, riders>>

Load(r) ==
    /\ rstate[r] = "idle"
    /\ queue[r] # <<>>
    /\ rstate' = [rstate EXCEPT ![r] = "loading"]
    /\ UNCHANGED <<loc, queue, riders>>

Board(g, r) ==
    /\ rstate[r] = "loading"
    /\ queue[r] # <<>>
    /\ Head(queue[r]) = g
    /\ Len(riders[r]) < Cap[r]
    /\ queue' = [queue EXCEPT ![r] = Tail(@)]
    /\ riders' = [riders EXCEPT ![r] = Append(@, g)]
    /\ loc' = [loc EXCEPT ![g] = <<"ride", r>>]
    /\ UNCHANGED rstate

Depart(r) ==
    /\ rstate[r] = "loading"
    /\ riders[r] # <<>>
    /\ Len(riders[r]) = Cap[r] \/ queue[r] = <<>>
    /\ rstate' = [rstate EXCEPT ![r] = "running"]
    /\ UNCHANGED <<loc, queue, riders>>

Arrive(r) ==
    /\ rstate[r] = "running"
    /\ rstate' = [rstate EXCEPT ![r] = "unloading"]
    /\ UNCHANGED <<loc, queue, riders>>

Unload(g, r) ==
    /\ rstate[r] = "unloading"
    /\ riders[r] # <<>>
    /\ Head(riders[r]) = g
    /\ riders' = [riders EXCEPT ![r] = Tail(@)]
    /\ loc' = [loc EXCEPT ![g] = Walk]
    /\ UNCHANGED <<rstate, queue>>

Idle(r) ==
    /\ rstate[r] = "unloading"
    /\ riders[r] = <<>>
    /\ rstate' = [rstate EXCEPT ![r] = "idle"]
    /\ UNCHANGED <<loc, queue, riders>>

Next ==
    \/ \E g \in Guests : Spawn(g) \/ Leaving(g) \/ Exit(g)
    \/ \E g \in Guests, r \in Rides : Join(g, r) \/ Board(g, r) \/ Unload(g, r)
    \/ \E r \in Rides : Load(r) \/ Depart(r) \/ Arrive(r) \/ Idle(r)

Fairness ==
    \A r \in Rides :
        /\ WF_vars(Load(r)) /\ WF_vars(Depart(r)) /\ WF_vars(Arrive(r)) /\ WF_vars(Idle(r))
        /\ \A g \in Guests : WF_vars(Board(g, r)) /\ WF_vars(Unload(g, r))

Spec == Init /\ [][Next]_vars /\ Fairness

Range(s) == {s[i] : i \in DOMAIN s}

Consistent ==
    \A g \in Guests, r \in Rides :
        /\ (loc[g] = <<"queue", r>>) <=> (g \in Range(queue[r]))
        /\ (loc[g] = <<"ride", r>>) <=> (g \in Range(riders[r]))

NoDuplicates ==
    \A r \in Rides : Len(queue[r]) = Cardinality(Range(queue[r])) /\ Len(riders[r]) = Cardinality(Range(riders[r]))

CapacityOK == \A r \in Rides : Len(riders[r]) <= Cap[r] /\ Len(queue[r]) <= QMax

RidersOnlyWhenActive == \A r \in Rides : riders[r] # <<>> => rstate[r] \in {"loading", "running", "unloading"}

RunningHasRiders == \A r \in Rides : rstate[r] = "running" => riders[r] # <<>>

Inv == TypeOK /\ Consistent /\ NoDuplicates /\ CapacityOK /\ RidersOnlyWhenActive /\ RunningHasRiders

QueuedGuestsRide == \A g \in Guests, r \in Rides : (loc[g] = <<"queue", r>>) ~> (loc[g] = <<"ride", r>>)
=============================================================================
