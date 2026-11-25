{{- define "ecommerce-backend.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ecommerce-backend.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "ecommerce-backend.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ecommerce-backend.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ecommerce-backend.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "ecommerce-backend.serverSelectorLabels" -}}
{{ include "ecommerce-backend.selectorLabels" . }}
app.kubernetes.io/component: server
{{- end -}}

{{- define "ecommerce-backend.workerSelectorLabels" -}}
{{ include "ecommerce-backend.selectorLabels" . }}
app.kubernetes.io/component: worker
{{- end -}}

{{- define "ecommerce-backend.labels" -}}
helm.sh/chart: {{ include "ecommerce-backend.chart" . }}
{{ include "ecommerce-backend.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}
