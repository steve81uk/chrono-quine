:- use_module(library(plunit)).
:- use_module('../rules/core').
:- use_module('../rules/positional').

:- begin_tests(core).

test(entropy_two_equal) :-
    entropy([a,b,a,b], H),
    abs(H - 1.0) < 1.0e-9.

test(freqs_count) :-
    freqs([a,a,b], F),
    memberchk(a-2, F).

test(bigram_pairs) :-
    bigrams([a,b,c], B),
    B == [a-b, b-c].

test(null_z_is_number) :-
    null_z([a,b,a,c,a,b,a,c,b,a], Z),
    number(Z).

test(initial_final) :-
    initial_final([[ku,ro],[ki,ro]], I, F),
    I == [ku,ki],
    F == [ro,ro].

:- end_tests(core).
