import S4.Check

/-!
# What holds of the resolver, for every document pair

The conformance contract of an xm transformer, as far as commands go, is that the Experience Model
arranges what the Event Model allows and neither grants nor quietly removes it.

- `never_grants`: a command rendered to a persona, on a written or a default surface, in any cell,
  is one whose initiator set in the Event Model holds an actor with that persona's role.
- `bare_form_kept`: a command that heads a slice and that no surface of the xm composes is rendered,
  in every cell, to every persona whose role its initiator set admits ("bare command forms MUST
  remain reachable").
- `conformance`: both.
- `unsent_nil`: where check C-i finds nothing, every command is automated or rendered to somebody.

The statements are over all `Em`, `Xm`, personas and cells: nothing about the four documents.
-/

namespace S4

theorem never_grants (em : Em) (xm : Xm) (p : Persona) (cell : Cell) (s : RSurface) (o : Offer)
    (hs : s ∈ resolve em xm p cell) (ho : o ∈ s.commands) (hr : o.rendered = true) :
    ∃ r, p.role = some r ∧ ∃ i ∈ em.initiatorsOf o.name, i.auto = false ∧ i.norm = normRole r := by
  simp only [resolve, List.mem_map] at hs
  obtain ⟨src, _, rfl⟩ := hs
  simp only [resolveSurface, List.mem_map] at ho
  obtain ⟨c, _, rfl⟩ := ho
  simp only [offer, admits] at hr ⊢
  cases hrole : p.role with
  | none => simp [hrole] at hr
  | some r =>
    simp only [hrole, List.any_eq_true, Bool.and_eq_true, Bool.not_eq_true', beq_iff_eq] at hr
    obtain ⟨i, hi, ha, hn⟩ := hr
    exact ⟨r, rfl, i, hi, ha, hn⟩

theorem bare_form_kept (em : Em) (xm : Xm) (p : Persona) (cell : Cell) (c : String)
    (hc : c ∈ em.commands) (hu : xm.composesCommand c = false) (ha : admits em p c = true) :
    ∃ s ∈ resolve em xm p cell, ∃ o ∈ s.commands, o.name = c ∧ o.rendered = true := by
  simp only [Em.commands, List.mem_eraseDups, List.mem_filterMap] at hc
  obtain ⟨sl, hsl, hcmd⟩ := hc
  have hitem : Item.command (bareItem c sl.line) ∈ (defaultSurface xm sl).compose := by
    simp [defaultSurface, defaultCommands, hcmd, hu]
  have hmem : defaultSurface xm sl ∈ allSurfaces em xm := by
    simp only [allSurfaces, defaultSurfaces, List.mem_append, List.mem_filter, List.mem_map]
    refine Or.inr ⟨⟨sl, hsl, rfl⟩, ?_⟩
    cases hcomp : (defaultSurface xm sl).compose with
    | nil => rw [hcomp] at hitem; cases hitem
    | cons _ _ => rfl
  refine ⟨resolveSurface em xm (allSurfaces em xm) p cell (defaultSurface xm sl), ?_,
    offer em xm (allSurfaces em xm) p cell sl.name (bareItem c sl.line), ?_, rfl, ha⟩
  · simp only [resolve, List.mem_map, List.mem_filter]
    refine ⟨_, ⟨hmem, ?_⟩, rfl⟩
    simp [Surface.appliesTo, Surface.active, During.isAll, defaultSurface]
  · simp only [resolveSurface, List.mem_map, Surface.commandItems, List.mem_filterMap]
    exact ⟨bareItem c sl.line, ⟨_, hitem, rfl⟩, rfl⟩

/-- The resolver neither grants a command the Event Model does not give a persona's role, nor drops
the bare form of a command the Experience Model left uncomposed. -/
theorem conformance (em : Em) (xm : Xm) (p : Persona) (cell : Cell) :
    (∀ s ∈ resolve em xm p cell, ∀ o ∈ s.commands, o.rendered = true →
      ∃ r, p.role = some r ∧ ∃ i ∈ em.initiatorsOf o.name, i.auto = false ∧ i.norm = normRole r) ∧
    (∀ c ∈ em.commands, xm.composesCommand c = false → admits em p c = true →
      ∃ s ∈ resolve em xm p cell, ∃ o ∈ s.commands, o.name = c ∧ o.rendered = true) :=
  ⟨fun s hs o ho hr => never_grants em xm p cell s o hs ho hr,
   fun c hc hu ha => bare_form_kept em xm p cell c hc hu ha⟩

/-- A document pair check C-i says nothing of: every command is automated, or some persona is
rendered it in some cell. -/
theorem unsent_nil (em : Em) (xm : Xm) (h : unsent em xm = []) (c : String) (hc : c ∈ em.commands) :
    em.automated c = true ∨
      ∃ p ∈ personas em xm, ∃ cell ∈ em.cells, ∃ s ∈ resolve em xm p cell, ∃ o ∈ s.commands,
        o.name = c ∧ o.rendered = true := by
  simp only [unsent, List.filter_eq_nil_iff] at h
  have hno := h c hc
  cases hauto : em.automated c with
  | true => exact Or.inl rfl
  | false =>
    refine Or.inr ?_
    simp only [hauto, Bool.not_false, Bool.true_and, Bool.not_eq_true', Bool.not_eq_false,
      List.any_eq_true, rendersTo, rendersIn, Bool.and_eq_true, beq_iff_eq] at hno
    obtain ⟨p, hp, cell, hcell, s, hs, o, ho, hn, hr⟩ := hno
    exact ⟨p, hp, cell, hcell, s, hs, o, ho, hn, hr⟩

#print axioms conformance
#print axioms unsent_nil

end S4
