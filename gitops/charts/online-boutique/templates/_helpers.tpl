{{- define "onlineboutique.scheduling" -}}
nodeSelector:
  workload: application
  workload-tier: {{ required "workloadTier is required" .workloadTier | quote }}
tolerations:
  - key: workload-tier
    operator: Equal
    value: {{ .workloadTier | quote }}
    effect: NoSchedule
{{- end }}

{{- define "onlineboutique.topologySpread" -}}
{{- if .root.Values.topologySpread.enabled }}
topologySpreadConstraints:
  - maxSkew: 1
    topologyKey: topology.kubernetes.io/zone
    whenUnsatisfiable: ScheduleAnyway
    labelSelector:
      matchLabels:
        app: {{ .service.name }}
{{- end }}
{{- end }}