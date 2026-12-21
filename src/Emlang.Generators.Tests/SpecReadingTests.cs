using AwesomeAssertions;
using Emlang.CodeGen;
using Xunit;

namespace Emlang.Generators.Tests;

/// <summary>
/// A spec that does not lint does not build (ADR 025). The generator reads a spec once,
/// through the Emlang library, and every finding of the library's linter becomes a finding of
/// the build that names the rule, the message and the line of the spec. The rules themselves
/// are the library's and are tested there; here: that the three games are clean, and that a
/// broken spec is reported where it is broken.
/// </summary>
public class SpecReadingTests
{
    public static TheoryData<string> Games => new(Fixture.Games.Select(game => game.Prefix));

    private static string Blindbudet => Fixture.Spec(Fixture.Blindbudet);

    private static SpecReading Read(string yaml) => SpecReading.Of(yaml, Fixture.IgnoredRules);

    // --- The three games ------------------------------------------------------------------

    [Theory]
    [MemberData(nameof(Games))]
    public void The_spec_of_a_game_reads_and_lints_clean_under_the_repository_configuration(string prefix)
    {
        var reading = Read(Fixture.Spec(Fixture.Game(prefix)));

        reading.Spec.Should().NotBeNull();
        reading.Findings.Should().BeEmpty();
    }

    [Fact]
    public void The_repository_configuration_ignores_one_rule() =>
        Fixture.IgnoredRules.Should().Equal("em-view-prop-untraced");

    /// <summary>What the configuration hides, counted: without it the build would warn where
    /// `em lint` without its configuration warns, and nothing would be an error.</summary>
    [Theory]
    [InlineData("Auction", 7)]
    [InlineData("Game", 9)]
    [InlineData("Tank", 6)]
    public void Without_the_configuration_the_ignored_rule_is_a_warning_and_nothing_else_is_found(string prefix, int warnings)
    {
        var reading = SpecReading.Of(Fixture.Spec(Fixture.Game(prefix)));

        reading.Findings.Should().HaveCount(warnings);
        reading.Findings.Should().OnlyContain(finding =>
            finding.Id == SpecFinding.LintWarning && !finding.IsError
            && finding.Message.StartsWith("em-view-prop-untraced: "));
    }

    [Theory]
    [MemberData(nameof(Games))]
    public void Every_prop_and_every_field_of_a_game_has_a_type_of_the_grammar(string prefix)
    {
        var spec = Fixture.Model(Fixture.Game(prefix));
        var fields = spec.Elements.SelectMany(e => e.Fields).Concat(spec.Types.Records.SelectMany(r => r.Fields)).ToList();

        fields.Should().NotBeEmpty();
        fields.Should().OnlyContain(field => field.Type != null && !(field.Type is EmUnknownType));
    }

    // --- A spec that does not lint --------------------------------------------------------

    [Fact]
    public void A_prop_typed_with_a_name_types_does_not_declare_is_an_error_on_its_line()
    {
        var spec = Fixture.Edit(Blindbudet, "          lots: Lot[] ", "          lots: Lott[] ");

        var reading = Read(spec);

        reading.Spec.Should().NotBeNull("the document is read; it is its meaning that is wrong");
        var finding = reading.Findings.Should().ContainSingle().Subject;
        finding.Should().BeEquivalentTo(new
        {
            Id = SpecFinding.LintError,
            IsError = true,
            Message = "em-type-unknown: prop 'lots' of event 'AuctionOpened' names the type 'Lott', which `types:` does not declare",
            Line = Fixture.LineOf(spec, "lots: Lott[]"),
        });
    }

    [Fact]
    public void A_scenario_value_outside_a_range_that_is_a_law_is_an_error_on_its_line()
    {
        var spec = Fixture.Edit(Blindbudet,
            "props: { playerId: nilsId, profit: 10, totalScore: 10 }   # 100 - 90",
            "props: { playerId: nilsId, profit: 101, totalScore: 10 }   # 100 - 90");

        var finding = Read(spec).Findings.Should().ContainSingle().Subject;

        finding.Id.Should().Be(SpecFinding.LintError);
        finding.Message.Should().StartWith("em-test-value-type: test \"highest bid wins and pays its bid\": prop 'profit' of event 'RoundScored' is `int (0..100)`, and `101` is outside the range");
        finding.Line.Should().Be(Fixture.LineOf(spec, "profit: 101"));
    }

    /// <summary>The same value on a command is no finding: there a range is the domain the
    /// business expects, and a scenario may show a value outside it being refused.</summary>
    [Fact]
    public void A_scenario_value_outside_the_range_of_a_command_prop_is_what_a_rejection_scenario_shows() =>
        Blindbudet.Should().Contain("lotIndex: 0, amount: -5 }")
            .And.Contain("lotIndex: -1, amount: 90 }", "both stand in the clean spec, on PlaceBid");

    [Fact]
    public void A_scenario_prop_the_element_does_not_declare_is_an_error()
    {
        var spec = Fixture.Edit(Blindbudet,
            "props: { firstLotIndex: 0, startedAt: startedAt }",
            "props: { firstLotIndex: 0, startedAt: startedAt, startedBy: martinId }");

        Read(spec).Findings.Should().ContainSingle()
            .Which.Message.Should().StartWith("em-test-prop-undeclared: test \"auction can be started\": prop 'startedBy' is not declared on event 'AuctionStarted'");
    }

    [Fact]
    public void A_command_with_no_during_is_an_error_on_the_command()
    {
        var spec = Fixture.Edit(Blindbudet, "        during: absent\n", "");

        var finding = Read(spec).Findings.Should().Contain(f => f.Message.StartsWith("em-lifecycle-missing: ")).Subject;

        finding.IsError.Should().BeTrue();
        finding.Message.Should().Contain("OpenAuction").And.Contain("during");
        finding.Line.Should().Be(Fixture.LineOf(spec, "      - c: OpenAuction"));
    }

    [Fact]
    public void A_mapping_that_misses_a_refused_phase_is_an_error()
    {
        var spec = Fixture.Edit(Blindbudet,
            "otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }   # the gear runs only while the auction does",
            "otherwise: { lobby: AuctionNotStarted }");

        Read(spec).Findings.Should().Contain(f => f.IsError && f.Message.StartsWith("em-lifecycle-") && f.Message.Contains("RevealLot"));
    }

    /// <summary>A rejection the lifecycle answers with is declared by naming it (`absent:`,
    /// `otherwise:`). Listed as an `x:` step of its command's slice it would be a case of the
    /// body's decision type (ADR 029), a rejection the body may return and never can: the
    /// linter refuses the step (Emlang 0.9.4), so the generator has nothing to guard against.</summary>
    [Fact]
    public void A_lifecycle_rejection_listed_as_an_x_step_is_an_error_on_the_step()
    {
        var spec = Fixture.Edit(Blindbudet, "\n      - x: AuctionPackNotFound\n", "\n      - x: AuctionPackNotFound\n      - x: AuctionAlreadyExists\n");

        var finding = Read(spec).Findings.Should().ContainSingle().Subject;

        finding.Id.Should().Be(SpecFinding.LintError);
        finding.Message.Should().StartWith(
            "em-lifecycle-rejection-as-step: rejection 'AuctionAlreadyExists' is an `x:` step of the slice of command 'OpenAuction' and the rejection its `otherwise:` names");
        finding.Line.Should().Be(Fixture.LineOf(spec, "      - x: AuctionAlreadyExists"));
    }

    /// <summary>The empty state is the model in `absent`, which is no value of the phase enum:
    /// the generated state starts its phase at the sentinel (ADR 030), so a default written on
    /// the prop would be a second, different start. The linter refuses it (`em-type-default`,
    /// Emlang 0.9.4); until then this generator had an EM0004 of its own for it.</summary>
    [Fact]
    public void A_default_on_the_phase_prop_is_an_error_of_the_linter_on_its_line()
    {
        var spec = Fixture.Edit(Blindbudet, "          phase: AuctionPhase\n", "          phase: AuctionPhase = lobby\n");

        var finding = Read(spec).Findings.Should().ContainSingle().Subject;

        finding.Id.Should().Be(SpecFinding.LintError);
        finding.IsError.Should().BeTrue();
        finding.Message.Should().StartWith(
            "em-type-default: prop 'phase' of state 'Game' has the default `lobby`: while the model is absent its `phase` has no value");
        finding.Line.Should().Be(Fixture.LineOf(spec, "phase: AuctionPhase = lobby"));
    }

    /// <summary>`(a implies b) and (not a implies c)` holds of every state and is exercised by
    /// none. A run of the histories used to say so (C5, a red test); the linter says it now,
    /// as a warning: EM0003 on the spec, which the Domain projects treat as an error.</summary>
    [Fact]
    public void An_invariant_no_state_can_exercise_is_a_warning_of_the_linter()
    {
        var spec = Fixture.Edit(Blindbudet,
            "holds: count(lots) >= 1\n",
            "holds: (count(lots) >= 1 implies count(players) >= 1) and (count(lots) < 1 implies count(players) >= 1)\n");

        var finding = Read(spec).Findings.Should().ContainSingle().Subject;

        finding.Id.Should().Be(SpecFinding.LintWarning);
        finding.IsError.Should().BeFalse();
        finding.Message.Should().StartWith("em-invariant-never-exercised: invariant \"an auction has a lot to play\" of 'Game': ");
    }

    // --- A text that is no emlang document ------------------------------------------------

    /// <summary>The library says where the YAML stops being YAML (EmSyntaxException, Emlang
    /// 0.9.3): the line and the column of the finding are its own, and so is the message.</summary>
    [Fact]
    public void A_yaml_syntax_error_is_one_error_with_its_line_and_no_model()
    {
        var spec = Fixture.Edit(Blindbudet, "\n      - c: OpenAuction\n", "\n      - c: OpenAuction: [\n");

        var reading = Read(spec);

        reading.Spec.Should().BeNull();
        var finding = reading.Findings.Should().ContainSingle().Subject;
        finding.Id.Should().Be(SpecFinding.Unreadable);
        finding.IsError.Should().BeTrue();
        var line = Fixture.LineOf(spec, "- c: OpenAuction: [");
        finding.Message.Should().StartWith($"yaml parse error at line {line}, column 23: ");
        finding.Line.Should().Be(line);
        finding.Column.Should().Be(23, "the column of the second colon, where the scalar stops being one");
    }

    /// <summary>The old readers of the generator skipped a key they did not know. The library
    /// refuses it, with the line.</summary>
    [Fact]
    public void A_key_the_dialect_does_not_know_is_refused_not_skipped()
    {
        var spec = Fixture.Edit(Blindbudet, "        during: absent\n", "        when: absent\n");

        var reading = Read(spec);

        reading.Spec.Should().BeNull();
        var finding = reading.Findings.Should().ContainSingle().Subject;
        finding.Id.Should().Be(SpecFinding.Unreadable);
        finding.Message.Should().Contain("unknown key \"when\"");
        finding.Line.Should().Be(Fixture.LineOf(spec, "        when: absent"));
    }

    /// <summary>The upstream spellings the old readers still took (`exception:`, `err:`) are
    /// not in the dialect.</summary>
    [Fact]
    public void The_upstream_spelling_of_a_rejection_is_refused()
    {
        var spec = Fixture.Edit(Blindbudet, "\n      - x: AuctionPackNotFound\n", "\n      - exception: AuctionPackNotFound\n");

        var reading = Read(spec);

        reading.Spec.Should().BeNull();
        reading.Findings.Should().ContainSingle().Which.Message.Should().Contain("unknown key \"exception\"");
    }

    // --- What the application's generator has no convention for ---------------------------

    [Fact]
    public void A_model_without_phases_is_valid_emlang_and_refused_by_this_generator()
    {
        var reading = SpecReading.Of(LifecycleSpec.Auction.Replace("phase: AuctionPhase", "gameId: Guid"));

        var finding = reading.Findings.Should().ContainSingle(f => f.Id == SpecFinding.Convention).Subject;
        finding.IsError.Should().BeTrue();
        finding.Message.Should().StartWith("s: Game has no `phase` prop");
    }

    [Fact]
    public void A_second_decision_model_is_valid_emlang_and_refused_by_this_generator()
    {
        var reading = SpecReading.Of(LifecycleSpec.Auction + """

              Second Model:
                steps:
                  - s: Ledger
                    props:
                      phase: AuctionPhase
            """);

        reading.Findings.Should().ContainSingle(f => f.Id == SpecFinding.Convention)
            .Which.Message.Should().Be("this application generates one decider per spec: s: Ledger is a second decision model beside s: Game");
    }

    /// <summary>A derived prop that takes arguments names them (`Guid playerId -> int`): the
    /// generated state record declares the member, so that a missing body does not compile
    /// (ADR 030, amendment), and a member needs the names of its parameters. The dialect
    /// takes a signature without names; this generator does not.</summary>
    [Fact]
    public void A_derived_prop_that_does_not_name_its_parameters_is_valid_emlang_and_refused_by_this_generator()
    {
        var spec = Fixture.Edit(Blindbudet, "          totalScore: Guid playerId -> int\n", "          totalScore: Guid -> int\n");

        var finding = Read(spec).Findings.Should().ContainSingle().Subject;

        finding.Id.Should().Be(SpecFinding.Convention);
        finding.IsError.Should().BeTrue();
        finding.Message.Should().StartWith("derived prop 'totalScore' does not name its parameters (`Guid -> int`)");
        finding.Line.Should().Be(Fixture.LineOf(spec, "totalScore: Guid -> int"));
    }

    /// <summary>A position in which a command is neither taken nor refused is the linter's to
    /// report (`em-lifecycle-missing`), and then the generator adds nothing. Where the
    /// configuration ignores that rule the document passes as emlang, and the generator, which
    /// writes a guard arm per position, says that it has none to write (EmAnswer.Undeclared,
    /// Emlang 0.9.4: the case it had no way to see while a null meant "taken").</summary>
    [Fact]
    public void A_position_left_undeclared_is_refused_by_this_generator_where_the_linter_is_told_not_to_say_so()
    {
        var spec = Fixture.Edit(Blindbudet,
            "otherwise: { lobby: AuctionNotStarted, ended: AuctionAlreadyEnded }   # the gear runs only while the auction does",
            "otherwise: { lobby: AuctionNotStarted }");

        Read(spec).Findings.Should().ContainSingle().Which.Message.Should().StartWith("em-lifecycle-missing: ");

        var finding = SpecReading.Of(spec, [.. Fixture.IgnoredRules, "em-lifecycle-missing"]).Findings.Should().ContainSingle().Subject;
        finding.Id.Should().Be(SpecFinding.Convention);
        finding.IsError.Should().BeTrue();
        finding.Message.Should().StartWith("c: RevealLot is neither taken nor refused in ended: ");
        finding.Line.Should().Be(Fixture.LineOf(spec, "      - c: RevealLot"));
    }

    /// <summary>The library refuses a text with an EmSyntaxException. Anything else it throws
    /// is a defect of the library, and the build says so in one error instead of the compiler
    /// reporting a dead generator (CS8785) and the hundred errors of the missing sources. No
    /// document is known to make it throw (the one that did reads since Emlang 0.9.4, below),
    /// so the reading that throws is handed in.</summary>
    [Fact]
    public void What_the_library_throws_is_one_error_of_the_build_and_no_dead_generator()
    {
        var reading = SpecReading.Guarded(() => throw new NullReferenceException("no types yet"));

        reading.Spec.Should().BeNull();
        var finding = reading.Findings.Should().ContainSingle().Subject;
        finding.Id.Should().Be(SpecFinding.Unreadable);
        finding.IsError.Should().BeTrue();
        finding.Message.Should().StartWith("the Emlang library failed on this document (NullReferenceException: no types yet)");
    }

    /// <summary>The document Emlang 0.9.3 threw on, found while the records were generated
    /// (ADR 030): an enum case as the default of a RECORD FIELD in `types:`. It reads.</summary>
    [Fact]
    public void An_enum_case_as_the_default_of_a_record_field_reads()
    {
        var reading = Read("""
            types:
              Colour: red | blue
              Chip:
                value: int
                colour: Colour = red
            slices:
              Board:
                - v: Chips
                  props:
                    chips: Chip[]
            """);

        reading.Findings.Should().BeEmpty();
        reading.Spec!.Types.Record("Chip")!.Find("colour")!.Default.Should().Be(new EmEnumLiteral("red"));
    }

    // --- The configuration ----------------------------------------------------------------

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("lint:\n  ignore: []\n")]
    [InlineData("fmt:\n  keys: short\n")]
    [InlineData("lint: [not, a, mapping")]
    public void A_configuration_that_names_no_rule_ignores_nothing(string? configuration) =>
        SpecReading.IgnoredRules(configuration).Should().BeEmpty();

    [Fact]
    public void The_ignored_rules_are_read_in_the_order_written() =>
        SpecReading.IgnoredRules("lint:\n  ignore:\n    - em-view-prop-untraced\n    - em-type-unused\n")
            .Should().Equal("em-view-prop-untraced", "em-type-unused");
}
