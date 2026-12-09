// FR-003: "SetSafe must allow an actor to access and read the latest published version of a script assigned directly to them or to one of their roles in that production."
module FR003

// FR-003 names actors as the users who read assigned scripts.
sig Actor {
  // The Domain Model states that each production has its own members and that access is production-scoped.
  roles: set Role
}

// The Domain Model states that each production has its own members, roles, materials, and permissions.
sig Production {
  // The Domain Model states that membership or access in one production does not grant access in another.
  members: set Actor
}

// The Domain Model states that roles belong to productions.
sig Role {
  // The Domain Model states that roles are scoped to a production.
  production: one Production
}

// FR-003 refers to scripts assigned directly to actors or to their roles in a production.
sig Script {
  // FR-003 scopes a script and its assignment to the production being accessed.
  production: one Production,
  // FR-003 permits a script to be assigned directly to an actor.
  directAssignees: set Actor,
  // FR-003 permits a script to be assigned to one or more roles.
  roleAssignees: set Role
}

// The Domain Model states that production materials are versioned and that earlier versions are retained.
sig Version {
  // The Domain Model states that each version belongs to a material.
  script: one Script,
  // The Domain Model states that published material versions have an order so that one can be latest.
  revision: one Int
}

// The Domain Model distinguishes published versions from other retained versions.
sig PublishedVersion in Version {}

// The Domain Model states that an actor's roles are production-scoped and the actor is a member of that production.
fact RoleMembershipIsProductionScoped {
  // The Domain Model says a member can access only roles held in that production.
  all a: Actor, r: Role |
    r in a.roles implies a in r.production.members
}

// The Domain Model states that assignments are to members or roles in the production containing the material.
fact AssignmentsAreProductionScoped {
  // The Domain Model scopes direct assignments to members of the material's production.
  all s: Script |
    s.directAssignees in s.production.members
  // The Domain Model scopes role assignments to roles in the material's production.
  all s: Script |
    s.roleAssignees in {r: Role | r.production = s.production}
}

// The Domain Model states that versions of a material have a latest version.
fact RevisionsAreUniquePerScript {
  // The Domain Model requires versions of the same script to be distinguishable in their order.
  all disj v, w: Version |
    v.script = w.script implies v.revision != w.revision
}

// FR-003 permits access to a script through direct assignment or assignment to one of the actor's roles in that production.
pred canAccess[a: Actor, s: Script] {
  // The Domain Model requires current membership in the same production.
  a in s.production.members
  // FR-003 permits a direct assignment or assignment to one of the actor's same-production roles.
  a in s.directAssignees or some r: a.roles & s.roleAssignees | r.production = s.production
}

// The Domain Model says users with access are shown the latest published version, while earlier versions are not current.
pred latestPublished[v: PublishedVersion] {
  // The Domain Model defines the current version as the latest published version of that script.
  no newer: PublishedVersion |
    newer.script = v.script and newer.revision > v.revision
}

// FR-003 requires an actor to access and read the latest published version of an assigned script.
pred canReadLatest[a: Actor, v: PublishedVersion] {
  // FR-003 requires the actor to have access to the script.
  canAccess[a, v.script]
  // FR-003 requires the version read to be the latest published one.
  latestPublished[v]
}

// FR-003 and NFR-001 require that reading be limited to a current member with a direct or same-production role assignment.
assert ReadRequiresMembershipAndAssignment {
  // FR-003 and NFR-001 require membership in the script's production.
  all a: Actor, v: PublishedVersion |
    canReadLatest[a, v] implies
      (a in v.script.production.members and
       (a in v.script.directAssignees or
        some r: a.roles & v.script.roleAssignees | r.production = v.script.production))
}

// FR-003 requires a read to return only the latest published version of its script.
assert ReadReturnsLatestPublishedVersion {
  // FR-003 requires the readable version to be the latest published version.
  all a: Actor, v: PublishedVersion |
    canReadLatest[a, v] implies latestPublished[v]
}

// Scenario-002 describes an actor reading a published script after membership and assignment are established.
run {
  // Scenario-002 requires an actor, a published script version, and a successful latest-version read.
  some a: Actor, v: PublishedVersion | canReadLatest[a, v]
} for 5

// FR-003 and NFR-001 require that an actor cannot read an unassigned script in a production.
check ReadRequiresMembershipAndAssignment for 5

// FR-003 requires the readable version to be latest and published.
check ReadReturnsLatestPublishedVersion for 5

// Assumptions not stated by the specification:
// 1. This is a static model of one system state; it does not model assignment changes, membership removal, publication events, or revocation timing.
// 2. Actor.roles records all roles held by an actor, and a role membership is valid only when the actor is a member of the role's production.
// 3. Every script, role, assignment, and version belongs to exactly one production through its script or role; cross-production assignments are excluded.
// 4. Revision is an integer ordering of a script's versions, with unique revisions per script; the specification does not define a version-order representation.
// 5. PublishedVersion is the subset of versions that have been published; the model does not represent drafts or publication timestamps.
// 6. The read operation is represented by canReadLatest being true; content delivery, rendering, and the precise interface behavior are outside the model.
// 7. A script with no published version has no readable latest version; Scenario-002 states a published version exists but FR-003 does not specify the no-version response.
