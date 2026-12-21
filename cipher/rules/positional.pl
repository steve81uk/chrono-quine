:- module(positional, [initial_final/3]).
:- use_module(library(lists)).

% Initial and final sign of each word: first probe for Linear A / Voynich.
initial_final(Words, Initials, Finals) :-
    findall(I, (member(W, Words), W = [I|_]), Initials),
    findall(F, (member(W, Words), last(W, F)), Finals).
