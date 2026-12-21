package com.yolhesaplayici.exception;

/** Son SUPER_ADMIN engellenmeye, silinmeye veya rolü değiştirilmeye çalışılırsa fırlatılır → 409 Conflict */
public class LastSuperAdminException extends RuntimeException {
    public LastSuperAdminException() {
        super("Sistemdeki son sistem sahibi hesabı üzerinde bu işlem yapılamaz");
    }
}
