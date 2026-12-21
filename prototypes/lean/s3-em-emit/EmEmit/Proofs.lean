import EmEmit.Emit

/-!
# What the compiler emits, stated and proved

About the model-level functions only: `resolve` (pass 1's merge of step occurrences) and
`surface` (pass 2's declarations before rendering). Nothing here is about strings, and
nothing is about the YAML walk in `Read.lean`: `raw` below is the list of step occurrences
that walk returns.

The result (`emitted_record_names`): for each kind, the records declared are exactly the
names that occur in the document for that kind; the union closes over exactly those records;
and the declarations are free of duplicates precisely when no name sits in two lanes.
-/

namespace EmEmit

/-! ## Lists -/

theorem nodup_snoc {α : Type} {l : List α} {a : α} (h : l.Nodup) (ha : a ∉ l) : (l ++ [a]).Nodup := by
  induction l with
  | nil => simp
  | cons x xs ih =>
    rw [List.nodup_cons] at h
    rw [List.cons_append, List.nodup_cons]
    refine ⟨?_, ih h.2 (fun hx => ha (List.mem_cons_of_mem _ hx))⟩
    intro hx
    rcases List.mem_append.mp hx with hx | hx
    · exact h.1 hx
    · have hxa : x = a := List.mem_singleton.mp hx
      exact ha (List.mem_cons.mpr (Or.inl hxa.symm))

/-- A map without duplicates is one-to-one on the list's members. -/
theorem eq_of_nodup_map {α β : Type} (f : α → β) (l : List α) (h : (l.map f).Nodup)
    (a : α) (ha : a ∈ l) (b : α) (hb : b ∈ l) (hab : f a = f b) : a = b := by
  induction l with
  | nil => exact absurd ha List.not_mem_nil
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons] at h
    rcases List.mem_cons.mp ha with hax | ha' <;> rcases List.mem_cons.mp hb with hbx | hb'
    · rw [hax, hbx]
    · exact absurd (List.mem_map.mpr ⟨b, hb', by rw [← hab, hax]⟩) h.1
    · exact absurd (List.mem_map.mpr ⟨a, ha', by rw [hab, hbx]⟩) h.1
    · exact ih h.2 ha' hb'

/-! ## One occurrence -/

theorem richer_key {x e : Element} (h : x.key = e.key) : (richer x e).key = x.key := by
  unfold richer
  split
  · exact h.symm
  · rfl

theorem upsert_keys_of_mem (acc : List Element) (e : Element) (h : e.key ∈ acc.map Element.key) :
    (upsert acc e).map Element.key = acc.map Element.key := by
  induction acc with
  | nil => simp at h
  | cons x xs ih =>
    rw [List.map_cons, List.mem_cons] at h
    by_cases hk : x.key = e.key
    · rw [upsert, ite_eq_left_of_eq_true _ _ (eq_true hk), List.map_cons, List.map_cons, richer_key hk]
    · rw [upsert, ite_eq_right_of_eq_false _ _ (eq_false hk), List.map_cons, List.map_cons,
        ih (h.resolve_left fun h' => hk h'.symm)]

theorem upsert_keys_of_not_mem (acc : List Element) (e : Element) (h : e.key ∉ acc.map Element.key) :
    (upsert acc e).map Element.key = acc.map Element.key ++ [e.key] := by
  induction acc with
  | nil => rfl
  | cons x xs ih =>
    rw [List.map_cons, List.mem_cons, not_or] at h
    have hk : ¬ x.key = e.key := fun h' => h.1 h'.symm
    rw [upsert, ite_eq_right_of_eq_false _ _ (eq_false hk), List.map_cons, List.map_cons, ih h.2, List.cons_append]

theorem mem_upsert_keys (acc : List Element) (e : Element) (k : Key) :
    k ∈ (upsert acc e).map Element.key ↔ k ∈ acc.map Element.key ∨ k = e.key := by
  by_cases hm : e.key ∈ acc.map Element.key
  · rw [upsert_keys_of_mem acc e hm]
    exact ⟨Or.inl, fun h => h.elim id fun h' => h' ▸ hm⟩
  · rw [upsert_keys_of_not_mem acc e hm, List.mem_append, List.mem_singleton]

theorem upsert_keys_nodup (acc : List Element) (e : Element) (h : (acc.map Element.key).Nodup) :
    ((upsert acc e).map Element.key).Nodup := by
  by_cases hm : e.key ∈ acc.map Element.key
  · rw [upsert_keys_of_mem acc e hm]; exact h
  · rw [upsert_keys_of_not_mem acc e hm]; exact nodup_snoc h hm

/-! ## The whole document -/

theorem foldl_upsert_nodup (raw acc : List Element) (h : (acc.map Element.key).Nodup) :
    ((raw.foldl upsert acc).map Element.key).Nodup := by
  induction raw generalizing acc with
  | nil => exact h
  | cons e es ih => exact ih (upsert acc e) (upsert_keys_nodup acc e h)

theorem mem_foldl_upsert_keys (raw acc : List Element) (k : Key) :
    k ∈ (raw.foldl upsert acc).map Element.key ↔ k ∈ acc.map Element.key ∨ k ∈ raw.map Element.key := by
  induction raw generalizing acc with
  | nil => simp
  | cons e es ih => rw [List.foldl_cons, ih, mem_upsert_keys, List.map_cons, List.mem_cons, or_assoc]

/-- Pass 1 keeps one element per key. -/
theorem resolve_keys_nodup (raw : List Element) : ((resolve raw).map Element.key).Nodup :=
  foldl_upsert_nodup raw [] List.nodup_nil

/-- Pass 1 neither invents a key nor loses one. -/
theorem mem_resolve_keys (raw : List Element) (k : Key) :
    k ∈ (resolve raw).map Element.key ↔ k ∈ raw.map Element.key := by
  unfold resolve
  rw [mem_foldl_upsert_keys]
  simp

theorem exists_raw_of_mem_resolve {raw : List Element} {x : Element} (h : x ∈ resolve raw) :
    ∃ e ∈ raw, e.key = x.key :=
  List.mem_map.mp ((mem_resolve_keys raw x.key).mp (List.mem_map.mpr ⟨x, h, rfl⟩))

theorem exists_resolved_of_mem_raw {raw : List Element} {e : Element} (h : e ∈ raw) :
    ∃ x ∈ resolve raw, x.key = e.key :=
  List.mem_map.mp ((mem_resolve_keys raw e.key).mpr (List.mem_map.mpr ⟨e, h, rfl⟩))

theorem key_eq {a b : Element} (h : a.key = b.key) : a.kind = b.kind ∧ a.lane = b.lane ∧ a.name = b.name := by
  simpa [Element.key] using h

theorem mem_own {kind : Kind} {doc : List Element} {e : Element} : e ∈ own kind doc ↔ e ∈ doc ∧ e.kind = kind := by
  simp [own]

/-- Both directions of the architecture test: a record is emitted for kind `k` under name `n`
exactly when the document has a step of kind `k` named `n`. -/
theorem mem_recordNames_resolve (raw : List Element) (k : Kind) (n : String) :
    n ∈ recordNames k (resolve raw) ↔ ∃ e ∈ raw, e.kind = k ∧ e.name = n := by
  unfold recordNames
  constructor
  · intro h
    obtain ⟨x, hx, hn⟩ := List.mem_map.mp h
    obtain ⟨hxm, hxk⟩ := mem_own.mp hx
    obtain ⟨e, he, hkey⟩ := exists_raw_of_mem_resolve hxm
    obtain ⟨h1, _, h3⟩ := key_eq hkey
    exact ⟨e, he, h1.trans hxk, h3.trans hn⟩
  · intro ⟨e, he, hk, hn⟩
    obtain ⟨x, hx, hkey⟩ := exists_resolved_of_mem_raw he
    obtain ⟨h1, _, h3⟩ := key_eq hkey
    exact List.mem_map.mpr ⟨x, mem_own.mpr ⟨hx, h1.trans hk⟩, h3.trans hn⟩

/-- No name of kind `k` sits in two lanes. -/
def LaneFunctional (k : Kind) (raw : List Element) : Prop :=
  ∀ a ∈ raw, ∀ b ∈ raw, a.kind = k → b.kind = k → a.name = b.name → a.lane = b.lane

theorem names_nodup_of_keys_nodup (k : Kind) (l : List Element) (hn : (l.map Element.key).Nodup)
    (hinj : ∀ a ∈ l, ∀ b ∈ l, a.kind = k → b.kind = k → a.name = b.name → a.key = b.key) :
    (recordNames k l).Nodup := by
  induction l with
  | nil => exact List.nodup_nil
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons] at hn
    have ih' := ih hn.2 fun a ha b hb => hinj a (List.mem_cons_of_mem _ ha) b (List.mem_cons_of_mem _ hb)
    unfold recordNames own at ih' ⊢
    by_cases hk : x.kind = k
    · rw [List.filter_cons_of_pos (by simpa using hk), List.map_cons, List.nodup_cons]
      refine ⟨?_, ih'⟩
      intro hmem
      obtain ⟨y, hy, hyn⟩ := List.mem_map.mp hmem
      obtain ⟨hym, hyk⟩ := mem_own.mp hy
      have hkey : x.key = y.key :=
        hinj x (List.mem_cons.mpr (Or.inl rfl)) y (List.mem_cons_of_mem _ hym) hk hyk hyn.symm
      exact hn.1 (by rw [hkey]; exact List.mem_map.mpr ⟨y, hym, rfl⟩)
    · rw [List.filter_cons_of_neg (by simpa using hk)]
      exact ih'

/-- The emitted record names are free of duplicates exactly when no name sits in two lanes. -/
theorem recordNames_resolve_nodup_iff (raw : List Element) (k : Kind) :
    (recordNames k (resolve raw)).Nodup ↔ LaneFunctional k raw := by
  constructor
  · intro h a ha b hb hak hbk hname
    obtain ⟨a', ha', hka⟩ := exists_resolved_of_mem_raw ha
    obtain ⟨b', hb', hkb⟩ := exists_resolved_of_mem_raw hb
    obtain ⟨a1, a2, a3⟩ := key_eq hka
    obtain ⟨b1, b2, b3⟩ := key_eq hkb
    have hab : a' = b' :=
      eq_of_nodup_map (fun e : Element => e.name) (own k (resolve raw)) h
        a' (mem_own.mpr ⟨ha', a1.trans hak⟩) b' (mem_own.mpr ⟨hb', b1.trans hbk⟩)
        (a3.trans (hname.trans b3.symm))
    rw [← a2, ← b2, hab]
  · intro h
    apply names_nodup_of_keys_nodup k _ (resolve_keys_nodup raw)
    intro a ha b hb hak hbk hname
    obtain ⟨a', ha', hka⟩ := exists_raw_of_mem_resolve ha
    obtain ⟨b', hb', hkb⟩ := exists_raw_of_mem_resolve hb
    obtain ⟨a1, a2, a3⟩ := key_eq hka
    obtain ⟨b1, b2, b3⟩ := key_eq hkb
    have hl : a'.lane = b'.lane :=
      h a' ha' b' hb' (a1.trans hak) (b1.trans hbk) (a3.trans (hname.trans b3.symm))
    show (a.kind, a.lane, a.name) = (b.kind, b.lane, b.name)
    rw [hak, hbk, ← a2, ← b2, hl, hname]

/-- The hypothesis is not idle: one event name in two lanes is declared twice. -/
theorem recordNames_can_repeat :
    ¬ (recordNames .event (resolve [⟨.event, "A", "X", []⟩, ⟨.event, "B", "X", []⟩])).Nodup := by
  decide

/-! ## Pass 2's declarations -/

theorem surface_record_names (t : Target) (k : Kind) (doc : List Element) :
    (surface t k doc).records.map (·.name) = recordNames k doc := by
  unfold surface recordNames
  rw [List.map_map]
  rfl

/-- The union is closed over exactly the records declared beside it. -/
theorem surface_cases (t : Target) (k : Kind) (doc : List Element) :
    (surface t k doc).cases = (surface t k doc).records.map (·.name) :=
  (surface_record_names t k doc).symm

/-- Pass 1 then pass 2, at the level of declarations. For a kind `k` (commands, events or
exceptions) and the step occurrences `raw` of a document:
1. a record named `n` is declared iff some step of kind `k` is named `n`;
2. the union's cases are the declared records, in the same order;
3. no record is declared twice iff no name of kind `k` sits in two lanes. -/
theorem emitted_record_names (t : Target) (k : Kind) (raw : List Element) :
    (∀ n, n ∈ (surface t k (resolve raw)).records.map (·.name) ↔ ∃ e ∈ raw, e.kind = k ∧ e.name = n) ∧
    (surface t k (resolve raw)).cases = (surface t k (resolve raw)).records.map (·.name) ∧
    (((surface t k (resolve raw)).records.map (·.name)).Nodup ↔ LaneFunctional k raw) := by
  refine ⟨?_, surface_cases t k (resolve raw), ?_⟩
  · rw [surface_record_names]; exact mem_recordNames_resolve raw k
  · rw [surface_record_names]; exact recordNames_resolve_nodup_iff raw k

end EmEmit
