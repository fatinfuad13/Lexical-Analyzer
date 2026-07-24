%option noyywrap

%{
#include <iostream>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include "SymbolTable.h"

using namespace std;

int line_count = 1;
int error_count = 0;
FILE *tokenout;
FILE *logout;

SymbolTable *st;

char string_buffer[4096];
char log_buffer[4096];

void print_keyword(const char* token, const char* lexeme) {
    fprintf(tokenout, "<%s> ", token);
    fprintf(logout, "Line no %d: Token <%s> Lexeme %s found\n\n", line_count, token, lexeme);
}

void print_operator(const char* token, const char* lexeme) {
    fprintf(tokenout, "<%s, %s> ", token, lexeme);
    fprintf(logout, "Line no %d: Token <%s> Lexeme %s found\n\n", line_count, token, lexeme);
}

int string_start_line = 0;
int comment_start_line = 0;

void report_error(int at_line, const char* error_msg, const char* lexeme, bool double_blank) {
    error_count++;
    if (double_blank)
        fprintf(logout, "Error at line no %d: %s %s\n\n\n", at_line, error_msg, lexeme);
    else
        fprintf(logout, "Error at line no %d: %s %s\n\n", at_line, error_msg, lexeme);
}

void insert_and_log(const char* lexeme, const char* type) {
    int bucket, pos;
    if (st->insert(lexeme, type)) {
        st->printAllScopes(logout);
    } else {
        st->lookUp(lexeme, bucket, pos);
        fprintf(logout, "< %s : %s > already exists in ScopeTable# %s at position %d, %d\n\n", lexeme, type, st->getCurrentScopeId().c_str(), bucket, pos);
    }
}

%}

%x MULTI_COMMENT
%x SINGLE_COMMENT
%x STRING_STATE

WHITESPACE      [ \t\f\r\v]+
NEWLINE         \n
DIGIT           [0-9]
LETTER          [a-zA-Z]
ID              [a-zA-Z_][a-zA-Z0-9_]*

INTEGER         {DIGIT}+
FLOAT           ({DIGIT}*\.{DIGIT}+|{DIGIT}+\.)([eE][+-]?{DIGIT}+)?|{DIGIT}+[eE][+-]?{DIGIT}+

CHAR_CONST      '([^\n'\\]|\\[nt\\'afrbv0])'
MULTI_CHAR      '([^\n'\\]|\\[nt\\'afrbv0]){2,}'
UNFINISHED_CHAR '([^\n'\\]|\\[nt\\'afrbv0])*
EMPTY_CHAR      ''

TOO_MANY_DEC    ({DIGIT}*\.{DIGIT}+)\.[0-9\.eE+-]*
ILL_FORMED_NUM  ({DIGIT}*\.{DIGIT}+|{DIGIT}+)[eE][+-]?({DIGIT}*\.{DIGIT}*|[0-9\.eE+-]*)
INVALID_SUFFIX  {INTEGER}{ID}|{FLOAT}{ID}

%%

{WHITESPACE}    { /* Do nothing */ }
{NEWLINE}       { line_count++; }

"if"            { print_keyword("IF", yytext); }
"else"          { print_keyword("ELSE", yytext); }
"goto"          { print_keyword("GOTO", yytext); }
"for"           { print_keyword("FOR", yytext); }
"while"         { print_keyword("WHILE", yytext); }
"long"          { print_keyword("LONG", yytext); }
"do"            { print_keyword("DO", yytext); }
"break"         { print_keyword("BREAK", yytext); }
"short"         { print_keyword("SHORT", yytext); }
"int"           { print_keyword("INT", yytext); }
"char"          { print_keyword("CHAR", yytext); }
"static"        { print_keyword("STATIC", yytext); }
"float"         { print_keyword("FLOAT", yytext); }
"double"        { print_keyword("DOUBLE", yytext); }
"unsigned"      { print_keyword("UNSIGNED", yytext); }
"void"          { print_keyword("VOID", yytext); }
"return"        { print_keyword("RETURN", yytext); }
"switch"        { print_keyword("SWITCH", yytext); }
"case"          { print_keyword("CASE", yytext); }
"default"       { print_keyword("DEFAULT", yytext); }
"continue"      { print_keyword("CONTINUE", yytext); }

"+"|"-"         { print_operator("ADDOP", yytext); }
"*"|"/"|"%"     { print_operator("MULOP", yytext); }
"++"|"--"       { print_operator("INCOP", yytext); }
"<"|"<="|">"|">="|"=="|"!=" { print_operator("RELOP", yytext); }
"="             { print_operator("ASSIGNOP", yytext); }
"&&"|"||"       { print_operator("LOGICOP", yytext); }
"!"             { print_operator("NOT", yytext); }
"("             { print_operator("LPAREN", yytext); }
")"             { print_operator("RPAREN", yytext); }
"{"             { 
                    print_operator("LCURL", yytext); 
                    st->enterScope(); 
                }
"}"             { 
                    print_operator("RCURL", yytext); 
                    st->exitScope(); 
                }
"["             { print_operator("LTHIRD", yytext); }
"]"             { print_operator("RTHIRD", yytext); }
","             { print_operator("COMMA", yytext); }
";"             { print_operator("SEMICOLON", yytext); }

{INTEGER}       {
                    fprintf(tokenout, "<CONST_INT, %s> ", yytext);
                    fprintf(logout, "Line no %d: Token <CONST_INT> Lexeme %s found\n\n", line_count, yytext);
                    insert_and_log(yytext, "CONST_INT");
                }

{FLOAT}         {
                    fprintf(tokenout, "<CONST_FLOAT, %s> ", yytext);
                    fprintf(logout, "Line no %d: Token <CONST_FLOAT> Lexeme %s found\n\n", line_count, yytext);
                    insert_and_log(yytext, "CONST_FLOAT");
                }

{CHAR_CONST}    {
                    char actual_char = yytext[1];
                    if (yytext[1] == '\\') {
                        switch(yytext[2]) {
                            case 'n': actual_char = '\n'; break;
                            case 't': actual_char = '\t'; break;
                            case '\\': actual_char = '\\'; break;
                            case '\'': actual_char = '\''; break;
                            case '\"': actual_char = '\"'; break;
                            case 'a': actual_char = '\a'; break;
                            case 'f': actual_char = '\f'; break;
                            case 'r': actual_char = '\r'; break;
                            case 'b': actual_char = '\b'; break;
                            case 'v': actual_char = '\v'; break;
                            case '0': actual_char = '\0'; break;
                            default: actual_char = yytext[2]; break;
                        }
                    }
                    fprintf(tokenout, "<CONST_CHAR, %c> ", actual_char);
                    fprintf(logout, "Line no %d: Token <CONST_CHAR> Lexeme %s found --> <CONST_CHAR, %c>\n\n", line_count, yytext, actual_char);
                    insert_and_log(yytext, "CONST_CHAR");
                }

{ID}            {
                    fprintf(tokenout, "<ID, %s> ", yytext);
                    fprintf(logout, "Line no %d: Token <ID> Lexeme %s found\n\n", line_count, yytext);
                    insert_and_log(yytext, "ID");
                }

\"              { 
                    string_buffer[0] = '\0'; 
                    log_buffer[0] = '\0';
                    strcat(log_buffer, "\"");
                    string_start_line = line_count;
                    BEGIN(STRING_STATE); 
                }

<STRING_STATE>\" {
                    strcat(log_buffer, "\"");
                    fprintf(tokenout, "<STRING, %s> ", string_buffer);
                    
                    // Added resolution arrow formatting just like the character tokens
                    fprintf(logout, "Line no %d: Token <STRING> Lexeme %s found --> <STRING, %s>\n\n", line_count, log_buffer, string_buffer);
                    BEGIN(INITIAL);
                }

<STRING_STATE>\\[\r]?\n {
                    // Line continuation inside string: adds to log but NOT to resolved string
                    strcat(log_buffer, yytext);
                    line_count++;
                }

<STRING_STATE>\\n { strcat(string_buffer, "\n"); strcat(log_buffer, yytext); }
<STRING_STATE>\\t { strcat(string_buffer, "\t"); strcat(log_buffer, yytext); }
<STRING_STATE>\\\\ { strcat(string_buffer, "\\"); strcat(log_buffer, yytext); }
<STRING_STATE>\\\' { strcat(string_buffer, "'"); strcat(log_buffer, yytext); }
<STRING_STATE>\\\" { strcat(string_buffer, "\""); strcat(log_buffer, yytext); }
<STRING_STATE>\\a { strcat(string_buffer, "\a"); strcat(log_buffer, yytext); }
<STRING_STATE>\\f { strcat(string_buffer, "\f"); strcat(log_buffer, yytext); }
<STRING_STATE>\\r { strcat(string_buffer, "\r"); strcat(log_buffer, yytext); }
<STRING_STATE>\\b { strcat(string_buffer, "\b"); strcat(log_buffer, yytext); }
<STRING_STATE>\\v { strcat(string_buffer, "\v"); strcat(log_buffer, yytext); }
<STRING_STATE>\\0 { strcat(string_buffer, "\0"); strcat(log_buffer, yytext); }

<STRING_STATE>[^\\\"\n]+ {
                    strcat(string_buffer, yytext);
                    strcat(log_buffer, yytext);
                }

<STRING_STATE><<EOF>> {
                    int len = strlen(log_buffer);
                    if (len > 0 && log_buffer[len-1] == '\n') log_buffer[len-1] = '\0';
                    report_error(string_start_line, "Unterminated string", log_buffer, false);
                    BEGIN(INITIAL);
                }
<STRING_STATE>\n {
                    report_error(string_start_line, "Unterminated string", log_buffer, false);
                    line_count++;
                    BEGIN(INITIAL);
                }

"//"            {
                    log_buffer[0] = '\0';
                    strcat(log_buffer, "//");
                    BEGIN(SINGLE_COMMENT);
                }

<SINGLE_COMMENT>\\[\r]?\n {
                    strcat(log_buffer, yytext);
                    line_count++;
                }

<SINGLE_COMMENT>\n {
                    // Logs on the line the comment ends, THEN increments newline
                    fprintf(logout, "Line no %d: Token <COMMENT> Lexeme %s found\n\n", line_count, log_buffer);
                    line_count++;
                    BEGIN(INITIAL);
                }

<SINGLE_COMMENT>[^\\\n]+ {
                    strcat(log_buffer, yytext);
                }
                
<SINGLE_COMMENT>\\ {
                    strcat(log_buffer, yytext);
                }

<SINGLE_COMMENT><<EOF>> {
                    fprintf(logout, "Line no %d: Token <COMMENT> Lexeme %s found\n\n", line_count, log_buffer);
                    BEGIN(INITIAL);
                }

"/*"            {
                    log_buffer[0] = '\0';
                    strcat(log_buffer, "/*");
                    comment_start_line = line_count;
                    BEGIN(MULTI_COMMENT);
                }

<MULTI_COMMENT>"*/" {
                    strcat(log_buffer, "*/");
                    fprintf(logout, "Line no %d: Token <COMMENT> Lexeme %s found\n\n", line_count, log_buffer);
                    BEGIN(INITIAL);
                }

<MULTI_COMMENT>\n {
                    strcat(log_buffer, yytext);
                    line_count++;
                }

<MULTI_COMMENT><<EOF>> {
                    int len = strlen(log_buffer);
                    if (len > 0 && log_buffer[len-1] == '\n') log_buffer[len-1] = '\0';
                    report_error(comment_start_line, "Unterminated comment", log_buffer, true);
                    BEGIN(INITIAL);
                }

<MULTI_COMMENT>. {
                    strcat(log_buffer, yytext);
                }

{TOO_MANY_DEC}      { report_error(line_count, "Too many decimal points", yytext, true); }
{ILL_FORMED_NUM}    { report_error(line_count, "Ill formed number", yytext, true); }
{INVALID_SUFFIX}    { report_error(line_count, "Invalid prefix on ID or invalid suffix on Number", yytext, false); }
{MULTI_CHAR}        { report_error(line_count, "Multi character constant error", yytext, true); }
{EMPTY_CHAR}        { report_error(line_count, "Empty character constant error", yytext, true); }
{UNFINISHED_CHAR}   { report_error(line_count, "Unterminated character", yytext, true); }

.                   { report_error(line_count, "Unrecognized character", yytext, false); }

%%

int main(int argc, char *argv[]) {
    if(argc != 2) {
        printf("Please provide input file name and try again\n");
        return 0;
    }
    
    FILE *fin = fopen(argv[1], "r");
    if(fin == NULL) {
        printf("Cannot open specified file\n");
        return 0;
    }
    
    tokenout = fopen("token.txt", "w");
    logout = fopen("log.txt", "w");
    
    st = new SymbolTable(7);
    
    yyin = fin;
    yylex();
    
    st->printAllScopes(logout); 
    fprintf(logout, "Total lines: %d\n", line_count);
    fprintf(logout, "Total errors: %d\n", error_count);
    
    delete st;
    fclose(yyin);
    fclose(tokenout);
    fclose(logout);
    return 0;
}