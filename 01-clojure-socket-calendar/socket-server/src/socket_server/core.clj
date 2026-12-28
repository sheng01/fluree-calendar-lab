(ns socket-server.core
  (:require [clojure.java.io :as io]
            [clj-http.client :as client]
            [cheshire.core :as json]))

;; Adjust port (8090 or 58090) and ledger name (e.g., "calendar:main") to match your Fluree server
(def fluree-base-url "http://localhost:8090/v1/fluree")
(def fluree-ledger "calendar:main")

(defn send-response [out message]
  (println "Sending response:" message)
  (.write out (str message "\n"))
  (.flush out))

(defn handle-event [event-data]
  (let [;; Fluree 4.2 JSON-LD payload using @context and @graph
        payload  {"@context" {"cal" "http://example.org"}
                  "@graph"   [{"@id"             (str "cal:event-" (:id event-data))
                               "@type"           "cal:Event"
                               "cal:title"       (:title event-data)
                               "cal:startTime"   (:start_time event-data)
                               "cal:endTime"     (:end_time event-data)
                               "cal:creator"     (or (:creator event-data) "Unknown")
                               "cal:modifiedBy"  (or (:last_modified_by event-data) "")
                               "cal:comment"     (or (:comment event-data) "")}]}
        url      (str fluree-base-url "/upsert/" fluree-ledger)
        response (client/post url
                              {:body             (json/generate-string payload)
                               :headers          {"Content-Type" "application/json"}
                               :throw-exceptions false})]
    (if (<= 200 (:status response) 299)
      "Event saved to Fluree 4.2 successfully"
      (str "Fluree error (" (:status response) "): " (:body response)))))

(defn handle-client [client]
  (with-open [in  (io/reader client)
              out (io/writer client)]
    (loop []
      (let [line (.readLine in)]
        (when line
          (println "Received message from Dart:" line)
          (let [parsed-message (json/parse-string line true)]
            (case (:action parsed-message)
              "create_event"
              (let [response-message (handle-event (:data parsed-message))]
                (send-response out response-message))
              (send-response out "Unknown action")))
          (recur))))))

(defn -main []
  (with-open [server (java.net.ServerSocket. 12345)]
    (println "Socket server started on port 12345")
    (while true
      (let [client (.accept server)]
        (future
          (try
            (with-open [c client]
              (println "Client connected")
              (handle-client c))
            (catch Exception e
              (println "Client error:" (.getMessage e)))))))))

(-main)





