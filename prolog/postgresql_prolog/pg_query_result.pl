:- module(pg_query_result, [
    query_result_from_messages/2,
    last_result_segment/2
]).

:- use_module(library(lists)).
:- use_module(library(postgresql_prolog/pg_protocol)).
:- use_module(library(postgresql_prolog/pg_types)).

/** <module> Classify PostgreSQL query result message batches.

Shared by simple and extended query paths: pick the last logical result
segment from a `read_until_ready/2` message list and map it to `ok`, `data/2`,
or `error/1`.
*/

query_result_from_messages(Msgs, Result) :-
    (   last_result_segment(Msgs, Segment)
    ->  result_from_segment(Segment, Result)
    ;   Result = unknown(Msgs)
    ).

result_from_segment(Segment, error(Fields)) :-
    member(error-Bytes, Segment),
    !,
    parse_error_fields(Bytes, Fields).
result_from_segment(Segment, data(Cols, Rows)) :-
    segment_row_desc(Segment, DescBytes),
    !,
    parse_row_description(DescBytes, Cols),
    extract_data(Cols, Segment, Rows).
result_from_segment(Segment, ok(Tag)) :-
    segment_cmd_complete(Segment, CmdBytes),
    !,
    parse_command_complete(CmdBytes, Tag).
result_from_segment(Segment, ok) :-
    member(empty-_, Segment).

last_result_segment(Msgs, Segment) :-
    last_result_segment(Msgs, none, Segment).

last_result_segment([], none, _) :-
    fail.
last_result_segment([], Segment, Segment).
last_result_segment([Message|Messages], _Current, Segment) :-
    result_segment_start(Message),
    !,
    take_until_terminal([Message|Messages], Next),
    drop_result_messages([Message|Messages], Remaining),
    last_result_segment(Remaining, Next, Segment).
last_result_segment([_|Messages], Current, Segment) :-
    last_result_segment(Messages, Current, Segment).

segment_row_desc(Msgs, DescBytes) :-
    member(row_desc-DescBytes, Msgs).

segment_cmd_complete(Msgs, CmdBytes) :-
    member(cmd_complete-CmdBytes, Msgs).

take_until_terminal([], []).
take_until_terminal([Message|_], [Message]) :-
    result_terminal_message(Message),
    !.
take_until_terminal([Message|Messages], [Message|Rest]) :-
    take_until_terminal(Messages, Rest).

result_segment_start(row_desc-_).
result_segment_start(cmd_complete-_).
result_segment_start(error-_).
result_segment_start(empty-_).

result_terminal_message(cmd_complete-_).
result_terminal_message(error-_).
result_terminal_message(empty-_).

drop_result_messages([], []).
drop_result_messages([Message|Messages], Messages) :-
    result_terminal_message(Message),
    !.
drop_result_messages([_|Messages], Remaining) :-
    drop_result_messages(Messages, Remaining).