:- module(core, [analyse/1, freqs/2, entropy/2, bigrams/2, cond_h/2, null_z/2]).
:- use_module(library(lists)).
:- use_module(library(random)).
:- use_module(library(aggregate)).

% Structure test: does conditional bigram entropy beat a shuffled null?
% Same method applies to sign sequences from Linear A or Voynich (EVA).

load_seq(File, Seq) :-
    exists_file(File),
    setup_call_cleanup(open(File, read, S), read(S, glyph_seq(Seq)), close(S)),
    !.
load_seq(_, []).

freqs(Seq, Fs) :-
    sort(Seq, U),
    findall(G-C, (member(G, U), aggregate_all(count, member(G, Seq), C)), Fs).

entropy(Seq, H) :-
    length(Seq, N), N > 0,
    freqs(Seq, Fs),
    findall(T, (member(_-C, Fs), P is C / N, T is -P * log(P) / log(2)), Ts),
    sum_list(Ts, H).

bigrams(Seq, Bs) :-
    findall(A-B, append(_, [A,B|_], Seq), Bs).

cond_h(Seq, H) :-
    bigrams(Seq, Bs), Bs = [_|_],
    entropy(Bs, H2),
    entropy(Seq, H1),
    H is H2 - H1.

null_z(Seq, Z) :-
    cond_h(Seq, Obs),
    findall(H, (between(1, 200, _), random_permutation(Seq, P), cond_h(P, H)), Hs),
    sum_list(Hs, S), length(Hs, K),
    Mean is S / K,
    findall(D, (member(H, Hs), D is (H - Mean) ** 2), Ds),
    sum_list(Ds, SS),
    Sd is sqrt(SS / K),
    (   Sd < 1.0e-9
    ->  Z = 0.0
    ;   Z is (Obs - Mean) / Sd
    ).

analyse(File) :-
    load_seq(File, Seq),
    length(Seq, N),
    (   N < 5
    ->  format("cipher: only ~d glyphs, need 5+ for analysis~n", [N])
    ;   entropy(Seq, H1), cond_h(Seq, Hc), null_z(Seq, Z),
        format("cipher: n=~d h1=~2f cond_h=~2f null_z=~2f~n", [N, H1, Hc, Z]),
        (   abs(Z) >= 3.0
        ->  format("cipher: verdict=structure beats shuffled null~n")
        ;   format("cipher: verdict=indistinguishable from noise~n")
        )
    ).
