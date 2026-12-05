% mweave.ch -- multibyte (UTF-8) support for WEAVE.
% Apply on top of TeX Live's weave.ch:
%   tie -c weave-all.ch weave.web weave.ch mweave.ch
% or
%   tie -m mweave.web weave.web weave.ch mweave.ch
%
% Changes:
%  * break_out may break a line between two multibyte characters
%    (with a `%'), and never splits a character in its last-resort break.
%  * Bytes >= 128 copied from comments and strings are kept apart from
%    WEAVE's internal control codes @'200..@'377.

@x [1.1] l.77 - MWEAVE: program name and banner
@d my_name=='weave'
@d banner=='This is WEAVE, Version 4.5'
@y
@d my_name=='mweave'
@d banner=='This is MWEAVE, Version 4.5-m0.1'
@z

@x [12.127] l.2234 - MWEAVE: documentation
preceded by another backslash or a \TeX\ comment marker. In the latter case, a
|'%'| is output at the break.
@y
preceded by another backslash or a \TeX\ comment marker. In the latter case, a
|'%'| is output at the break.

[MWEAVE] A line of Japanese (or other) text encoded in UTF-8 often has no
blanks at all. Such a line may also be broken between two multibyte
characters, again with a |'%'| at the break, so that no character is ever
split into pieces. We never break inside a control sequence name, because
p\TeX\ and up\TeX\ allow multibyte letters there.
@^MWEAVE changes@>
@z

@x [12.127] l.2237 - MWEAVE: break between multibyte characters
@p procedure break_out; {finds a way to break the output line}
@y
@d is_mb_lead(#)==((#>=@"C0)and(#<=@"F7)) {first byte of a UTF-8 sequence}
@d is_mb_cont(#)==((#>=@"80)and(#<=@"BF)) {later byte of a UTF-8 sequence}

@p @<Declare the function |mb_break_ok|@>@;
procedure break_out; {finds a way to break the output line}
@z

@x [12.127] l.2249 - MWEAVE
    begin flush_buffer(k-1,true,true); return;
    end;
  decr(k);
@y
    begin flush_buffer(k-1,true,true); return;
    end;
  if (k<out_ptr)and(d>=@'200)and is_mb_lead(out_buf[k+1]) then
    if mb_break_ok(k) then
      begin flush_buffer(k,true,true); return;
      end;
  decr(k);
@z

@x [12.128] l.2264 - MWEAVE: never split a multibyte character
flush_buffer(out_ptr-1,true,true); return;
end
@y
k:=out_ptr-1;
while (k>1)and is_mb_cont(out_buf[k+1]) do decr(k);
flush_buffer(k,true,true); return;
end

@ [MWEAVE] A break after |out_buf[k]| (the last byte of a multibyte
character) is allowed unless the run of letters and multibyte bytes that
ends at position |k| is the name of a control sequence, that is, unless it
is preceded by a backslash that is not itself escaped.

@<Declare the function |mb_break_ok|@>=
function mb_break_ok(@!k:integer):boolean;
label done,exit;
var j:integer; {index into |out_buf|}
@!c:ASCII_code; {character from the buffer}
begin j:=k; mb_break_ok:=true;
loop@+  begin if j=0 then return; {the run starts the line}
  c:=out_buf[j];
  if (c>=@'200)or((c>="a")and(c<="z"))or((c>="A")and(c<="Z")) then decr(j)
  else goto done;
  end;
done: if (c="\") then
  if (j=1)or(out_buf[j-1]<>"\") then mb_break_ok:=false;
exit:end;
@z

@x [13.136] l.2380 - MWEAVE: keep bytes >=128 apart from control codes
@d app_tok(#)==begin if tok_ptr+2>max_toks then overflow('token');
  tok_mem[tok_ptr]:=#; incr(tok_ptr);
  end
@y
@d app_tok(#)==begin if tok_ptr+2>max_toks then overflow('token');
  tok_mem[tok_ptr]:=#; incr(tok_ptr);
  end

@ [MWEAVE] \.{WEAVE} uses the codes |@'200..@'377| in |tok_mem| for
control tokens like |force| or |math_rel|, so a byte of a UTF-8 character
copied from a comment or a string would be taken for one of them. Such a
byte |b| is therefore stored as |b+raw_byte_flag|, a value that lies
between |@'400| and |id_flag| and is never used otherwise; |get_output|
outputs it unchanged.
@^MWEAVE changes@>

@d raw_byte_flag=@'400 {added to a byte |>=@'200| from the input}
@d app_byte(#)==if #>=@'200 then app_tok(#+raw_byte_flag)@+else app_tok(#)
@z

@x [13.136] l.2398 - MWEAVE
  app_tok(c);
@y
  app_byte(c);
@z

@x [13.137] l.2415 - MWEAVE
  begin app_tok(buffer[loc]); incr(loc);
@y
  begin app_byte(buffer[loc]); incr(loc);
@z

@x [16.189] l.3685 - MWEAVE
  app_tok(buffer[j]); incr(j);
@y
  app_byte(buffer[j]); incr(j);
@z

@x [16.190] l.3693 - MWEAVE
for j:=id_first to id_loc-1 do app_tok(buffer[j]);
@y
for j:=id_first to id_loc-1 do app_byte(buffer[j]);
@z

@x [17.206] l.3965 - MWEAVE: output raw bytes
if a>=@'400 then
@y
if (a>=raw_byte_flag)and(a<id_flag) then
  begin out(a-raw_byte_flag); goto restart; {a byte of a multibyte character}
  end;
if a>=@'400 then
@z
