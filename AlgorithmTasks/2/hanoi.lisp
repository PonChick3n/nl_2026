(defvar *moves* 0)
(defvar *print-moves* t)

(defun move (disk from to)
  (incf *moves*)
  (when *print-moves*
    (format t "~a. Диск ~a: ~a -> ~a~%" *moves* disk from to)))

(defun hanoi (n from to via)
  (when (> n 0)
    (hanoi (- n 1) from to via)
    (move n from via)
    (hanoi (- n 1) to from via)
    (move n via to)
    (hanoi (- n 1) from to via)))

(defun count-moves (n)
  (setf *moves* 0)
  (hanoi n "A" "C" "B")
  *moves*)

(defun main ()
  (let ((arg (second sb-ext:*posix-argv*)))
    (when arg
      (format t "Ходы для ~a дисков:~%" arg)
      (count-moves (parse-integer arg))
      (terpri)))
  (setf *print-moves* nil)
  (format t "Дисков | Ходов | 3^n - 1~%")
  (loop for n from 1 to 10
        do (format t "~6d | ~5d | ~7d~%" n (count-moves n) (- (expt 3 n) 1))))

(main)
