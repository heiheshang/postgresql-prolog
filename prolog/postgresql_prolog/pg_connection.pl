:- module(pg_connection, [
    get_connection_stream/2
]).

:- use_module(library(socket)).

/** <module> Connection handle utilities.

Maps a `pg_conn/6` term or a raw protocol stream to the underlying
TCP stream. Internal helper for orchestration modules.
*/

get_connection_stream(pg_conn(Stream, _, _, _, _, _), Stream).
get_connection_stream(Stream, Stream) :-
    is_stream(Stream).