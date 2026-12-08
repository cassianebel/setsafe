// SetSafe: FR-002 and Scenario-005
// Assumptions: one contract with multiple published versions;
// assignments and current version remain fixed during signing;
// users are authenticated and have reviewed the contract;
// each signing operation records one member-version pair;
// repeated signing is idempotent. Signature content is abstracted.
// No time intervals are needed for this requirement.

// FR-002: an assigned cast member can sign a contract.
sig CastMember {}
// FR-002: signing status is specific to a contract version.
sig Version {}
// FR-002: signing applies to the latest published version.
one sig Contract {
  assignees: set CastMember,
  latest: one Version
}
// Scenario-005: record each cast member's signing status.
sig State {
  signed: CastMember -> Version
}

// FR-002: only an assigned member can sign the latest version.
pred sign[before, after: State, m: CastMember, v: Version] {
  // FR-002: the signer must be assigned.
  m in Contract.assignees
  // FR-002: only the latest version can be signed.
  v = Contract.latest
  // FR-002: record only this member-version pair.
  after.signed = before.signed + (m -> v)
}

// FR-002: one signature must not count for another member or version.
assert SignatureIsolation {
  all b, a: State, m: CastMember, v: Version |
    sign[b, a, m, v] implies
      (all other: CastMember, ver: Version |
        (other != m or ver != v) implies
          ((other -> ver in a.signed) iff (other -> ver in b.signed)))
}

// FR-002: demonstrate signing without affecting another assignee or version.
pred Example {
  some disj b, a: State, disj m, other: CastMember, old: Version |
    m + other in Contract.assignees and
    old != Contract.latest and
    b.signed = m -> old and
    sign[b, a, m, Contract.latest]
}

// Expected: an instance exists.
run Example for 4
// Expected: no counterexample within scope.
check SignatureIsolation for 4
