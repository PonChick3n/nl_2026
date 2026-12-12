(defn best-chain [best sorted i from]
  (let [{:keys [start cost]} (sorted i)
        own (when (<= start from)
              {:total cost :prev nil})
        extended (for [j (range i)
                       :when (best j)
                       :when (>= (:end (sorted j)) start)]
                   {:total (+ cost (:total (best j))) :prev j})
        options (remove nil? (cons own extended))]
    (when (seq options)
      (apply min-key :total options))))

(defn restore [best sorted i]
  (loop [i i
         chosen '()]
    (if (nil? i)
      chosen
      (recur (:prev (best i)) (cons (sorted i) chosen)))))

(defn cheapest-cover [[from to] intervals]
  (let [sorted (vec (sort-by :end intervals))
        best (reduce (fn [best i] (conj best (best-chain best sorted i from)))
                     []
                     (range (count sorted)))
        finals (filter #(and (best %) (>= (:end (sorted %)) to))
                       (range (count sorted)))]
    (when (seq finals)
      (let [last-i (apply min-key #(:total (best %)) finals)]
        {:total (:total (best last-i))
         :chosen (restore best sorted last-i)}))))

(defn show [[from to] intervals]
  (println (str "Отрезок [" from ", " to "]"))
  (doseq [{:keys [start end cost]} intervals]
    (println (str "  [" start ", " end "] стоимость " cost)))
  (if-let [{:keys [total chosen]} (cheapest-cover [from to] intervals)]
    (do
      (println "Выбраны:")
      (doseq [{:keys [start end cost]} chosen]
        (println (str "  [" start ", " end "] стоимость " cost)))
      (println "Общая стоимость:" total))
    (println "Покрыть отрезок нельзя"))
  (println))

(defn interval [start end cost]
  {:start start :end end :cost cost})

(show [0 10] [(interval 0 10 10)
              (interval 0 4 2)
              (interval 3 7 2)
              (interval 6 10 3)])

(show [0 10] [(interval 0 6 4)
              (interval 5 10 4)
              (interval 0 3 1)
              (interval 2 8 2)
              (interval 7 10 1)])

(show [0 10] [(interval 0 4 1)
              (interval 5 10 1)])
