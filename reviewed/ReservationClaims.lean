import Reservation

/- Changes to these reviewed requirements go through their own maintainer review. -/
namespace ReviewedReservation

def expectedReserve (capacity used request : Nat) : Option Nat :=
  if used + request ≤ capacity then some (used + request) else none

-- The candidate cannot quietly change the shared model under the theorem types.
example : Reservation.reserve = expectedReserve := rfl

example : ∀ (capacity used request : Nat), used + request ≤ capacity →
    Reservation.reserve capacity used request = some (used + request) :=
  @Reservation.accept_if_fits

example : ∀ (capacity used request : Nat), (¬ used + request ≤ capacity) →
    Reservation.reserve capacity used request = none :=
  @Reservation.reject_if_exceeds

example : ∀ (capacity used request next : Nat),
    Reservation.reserve capacity used request = some next → next ≤ capacity :=
  @Reservation.accepted_within_capacity

end ReviewedReservation
