.MODEL SMALL
.STACK 100H

.DATA
    ; --- UI & Menu Strings ---
    HEADER      DB 13, 10, "================================"
                DB 13, 10, "   EMPLOYEE PAYROLL SYSTEM"
                DB 13, 10, "================================$"
    GUEST_MENU  DB 13, 10, "1. HR Login (Management)"
                DB 13, 10, "2. View My Payslip (Employee)"
                DB 13, 10, "3. Exit"
                DB 13, 10, "Select Option: $"
    HR_MENU     DB 13, 10, "1. Add Employee"
                DB 13, 10, "2. Update Employee"
                DB 13, 10, "3. Department Report"
                DB 13, 10, "4. Logout"
                DB 13, 10, "5. Exit"
                DB 13, 10, "Select Option: $" 

    ; --- Feature 05 Strings ---
    STR_BASIC   DB 13, 10, "Basic Salary:  $"
    STR_BONUS   DB 13, 10, "Bonus (10%):   +$"
    STR_TAX     DB 13, 10, "Tax (5%):      -$"
    STR_NET     DB 13, 10, "NET SALARY:    $"
    
    ; --- Messages ---
    LOGIN_MSG   DB 13, 10, "Enter 4-Digit HR PIN: $"
    LOGIN_FAIL  DB 13, 10, "Invalid PIN! Access Denied.$"
    PROMPT_ID   DB 13, 10, "Enter Employee ID (0-255): $"
    PROMPT_NAME DB 13, 10, "Enter Name: $"
    PROMPT_DEPT DB 13, 10, "Enter Dept (1-IT, 2-HR, 3-Sales): $"
    PROMPT_SAL  DB 13, 10, "Enter Basic Salary: $"
    NOT_FOUND   DB 13, 10, "Error: No Employee Record Found!$"
    REC_ADDED   DB 13, 10, "Action Successful!$"
    FULL_MSG    DB 13, 10, "Error: Database Full!$"

    ; --- Feature 06 Strings ---
    REPT_HDR    DB 13, 10, "--- DEPT TOTAL NET COST ---$"
    DEPT_NAME_1 DB 13, 10, "IT Dept Total:    $"
    DEPT_NAME_2 DB 13, 10, "HR Dept Total:    $"
    DEPT_NAME_3 DB 13, 10, "Sales Dept Total: $"

    NEWLINE     DB 13, 10, "$"
    STAR        DB "*$"

    ; --- Variables & Database ---
    LOGGED_IN   DB 0        
    SECRET_PIN  DB '1', '2', '3', '4'
    EMP_COUNT   DB 0
    MAX_EMP     EQU 5
    DEPT_TOTAL  DW 0
    
    EMP_IDS     DB MAX_EMP DUP(0)
    EMP_DEPTS   DB MAX_EMP DUP(0)
    EMP_SALS    DW MAX_EMP DUP(0)
    EMP_NAMES   DB MAX_EMP * 10 DUP('$')

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

MENU_START:
    LEA DX, NEWLINE
    MOV AH, 09H
    INT 21H
    LEA DX, HEADER
    MOV AH, 09H
    INT 21H

    CMP LOGGED_IN, 1
    JE  HR_SECTION

; --- GUEST MENU ---
    LEA DX, GUEST_MENU
    MOV AH, 09H
    INT 21H
    MOV AH, 01H
    INT 21H
    CMP AL, '1'
    JE  DO_LOGIN
    CMP AL, '2'
    JE  VIEW_PAY_PUBLIC
    CMP AL, '3'
    JE  CLOSE_APP
    JMP MENU_START

HR_SECTION:
    LEA DX, HR_MENU
    MOV AH, 09H
    INT 21H
    MOV AH, 01H
    INT 21H
    CMP AL, '1'
    JE  ADD_EMP
    CMP AL, '2'
    JE  UPD_EMP
    CMP AL, '3'
    JE  DEPT_REP
    CMP AL, '4'
    JE  DO_LOGOUT
    CMP AL, '5'
    JE  CLOSE_APP
    JMP MENU_START

; --- FEATURE 02: LOGIN ---
DO_LOGIN:
    LEA DX, LOGIN_MSG
    MOV AH, 09H
    INT 21H
    MOV CX, 4
    MOV SI, 0
L_PIN:
    MOV AH, 08H
    INT 21H
    CMP AL, SECRET_PIN[SI]
    JNE L_BAD
    LEA DX, STAR
    MOV AH, 09H
    INT 21H
    INC SI
    LOOP L_PIN
    MOV LOGGED_IN, 1
    JMP MENU_START
L_BAD:
    LEA DX, LOGIN_FAIL
    MOV AH, 09H
    INT 21H
    JMP MENU_START

DO_LOGOUT:
    MOV LOGGED_IN, 0
    JMP MENU_START

; --- FEATURE 01: ADD EMPLOYEE ---
ADD_EMP:
    MOV BL, EMP_COUNT
    XOR BH, BH
    CMP BL, MAX_EMP
    JAE A_FULL
    
    LEA DX, PROMPT_ID
    MOV AH, 09H
    INT 21H
    CALL INPUT_NUM
    MOV EMP_IDS[BX], AL
    
    LEA DX, PROMPT_DEPT
    MOV AH, 09H
    INT 21H
    MOV AH, 01H
    INT 21H
    SUB AL, '0'
    MOV EMP_DEPTS[BX], AL

    LEA DX, PROMPT_NAME
    MOV AH, 09H
    INT 21H  
    MOV AL, EMP_COUNT
    MOV CL, 10
    MUL CL
    MOV SI, AX
    MOV CX, 10
N_LOOP:
    MOV AH, 01H
    INT 21H
    CMP AL, 13
    JE  N_PAD
    MOV EMP_NAMES[SI], AL
    INC SI
    LOOP N_LOOP
    JMP S_IN
N_PAD:
    MOV EMP_NAMES[SI], ' ' 
    INC SI
    LOOP N_PAD
S_IN:
    LEA DX, PROMPT_SAL
    MOV AH, 09H
    INT 21H
    CALL INPUT_NUM
    MOV BL, EMP_COUNT
    XOR BH, BH
    SHL BX, 1
    MOV EMP_SALS[BX], AX  
    INC EMP_COUNT
    LEA DX, REC_ADDED
    MOV AH, 09H
    INT 21H
    JMP MENU_START
A_FULL:
    LEA DX, FULL_MSG
    MOV AH, 09H
    INT 21H
    JMP MENU_START

; --- FEATURE 04: UPDATE RECORD ---
UPD_EMP:
    MOV CL, EMP_COUNT
    XOR CH, CH
    JCXZ U_NONE         

    LEA DX, PROMPT_ID
    MOV AH, 09H
    INT 21H
    CALL INPUT_NUM
    MOV SI, 0
U_FIND:
    CMP AL, EMP_IDS[SI]
    JE  U_DO
    INC SI
    LOOP U_FIND
U_NONE:
    LEA DX, NOT_FOUND
    MOV AH, 09H
    INT 21H
    JMP MENU_START
U_DO:
    LEA DX, PROMPT_SAL
    MOV AH, 09H
    INT 21H
    CALL INPUT_NUM
    MOV BX, SI
    SHL BX, 1
    MOV EMP_SALS[BX], AX
    LEA DX, REC_ADDED
    MOV AH, 09H
    INT 21H
    JMP MENU_START

; --- FEATURE 05: VIEW PAYSLIP ---
VIEW_PAY_PUBLIC:
    MOV CL, EMP_COUNT
    XOR CH, CH
    JCXZ P_NONE         

    LEA DX, PROMPT_ID
    MOV AH, 09H
    INT 21H
    CALL INPUT_NUM
    MOV SI, 0
P_SEARCH:
    CMP AL, EMP_IDS[SI]
    JE  P_SHOW_DATA
    INC SI
    LOOP P_SEARCH
P_NONE:
    LEA DX, NOT_FOUND
    MOV AH, 09H
    INT 21H
    JMP MENU_START
P_SHOW_DATA:
    MOV BX, SI
    SHL BX, 1
    MOV BP, EMP_SALS[BX] ; BP = Basic
    
    LEA DX, STR_BASIC
    MOV AH, 09H
    INT 21H
    MOV AX, BP
    CALL PRINT_NUM

    LEA DX, STR_BONUS
    MOV AH, 09H
    INT 21H
    MOV AX, BP
    MOV CX, 10
    XOR DX, DX
    DIV CX              
    MOV SI, AX          ; Bonus
    CALL PRINT_NUM

    LEA DX, STR_TAX
    MOV AH, 09H
    INT 21H
    MOV AX, BP
    MOV CX, 20
    XOR DX, DX
    DIV CX              
    MOV DI, AX          ; Tax
    CALL PRINT_NUM

    LEA DX, STR_NET
    MOV AH, 09H
    INT 21H
    MOV AX, BP
    SUB AX, DI
    ADD AX, SI
    CALL PRINT_NUM
    JMP MENU_START

; --- FEATURE 06: DEPT REPORT ---
DEPT_REP:
    LEA DX, REPT_HDR
    MOV AH, 09H
    INT 21H
    MOV DL, 1           
DR_LOOP:
    PUSH DX             
    MOV DEPT_TOTAL, 0   
    
    MOV CL, EMP_COUNT
    XOR CH, CH
    JCXZ DR_PRNT        
    
    MOV SI, 0
DR_INNER:
    MOV AL, EMP_DEPTS[SI]
    POP DX              
    PUSH DX
    CMP AL, DL          
    JNE DR_NEXT
    
    MOV BX, SI
    SHL BX, 1
    MOV AX, EMP_SALS[BX]
    CALL CALC_NET_PROC
    ADD DEPT_TOTAL, AX  
DR_NEXT:
    INC SI
    LOOP DR_INNER

DR_PRNT:
    POP DX              
    PUSH DX             
    
    CMP DL, 1
    JE  R_IT
    CMP DL, 2
    JE  R_HR
    LEA DX, DEPT_NAME_3
    JMP R_DO
R_IT: LEA DX, DEPT_NAME_1
    JMP R_DO
R_HR: LEA DX, DEPT_NAME_2
R_DO:
    MOV AH, 09H
    INT 21H
    MOV AX, DEPT_TOTAL
    CALL PRINT_NUM
    
    POP DX
    INC DL
    CMP DL, 4
    JL  DR_LOOP
    JMP MENU_START

CLOSE_APP:
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

; --- FEATURE 03: CALCULATE NET ---
CALC_NET_PROC PROC
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, AX
    MOV CX, 20
    XOR DX, DX
    DIV CX
    MOV DI, AX          ; Tax (5%)
    MOV AX, BX
    MOV CX, 10
    XOR DX, DX
    DIV CX              ; Bonus (10%)
    ADD AX, BX
    SUB AX, DI
    POP DX
    POP CX
    POP BX
    RET
CALC_NET_PROC ENDP

; --- UTILITIES ---
INPUT_NUM PROC
    PUSH BX
    PUSH CX
    XOR BX, BX
    MOV CX, 10
I_L:
    MOV AH, 01H
    INT 21H
    CMP AL, 13
    JE  I_F
    SUB AL, '0'
    XOR AH, AH
    PUSH AX
    MOV AX, BX
    MUL CX
    MOV BX, AX
    POP AX
    ADD BX, AX
    JMP I_L
I_F:
    MOV AX, BX
    POP CX
    POP BX
    RET
INPUT_NUM ENDP

PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV CX, 0
    MOV BX, 10
PN1:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    OR AX, AX
    JNZ PN1
PN2:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP PN2
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

END MAIN