{{/*
Имя чарта; переопределяется через .Values.nameOverride.
*/}}
{{- define "homework-app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Полное имя приложения: <release>-<chart>, обрезанное до 63 символов (ограничение DNS-метки).
Если имя релиза уже содержит имя чарта, имя релиза используется как есть.
*/}}
{{- define "homework-app.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Имя и версия чарта; используются в метке helm.sh/chart.
*/}}
{{- define "homework-app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Общие метки (рекомендуемые метки Kubernetes).
*/}}
{{- define "homework-app.labels" -}}
helm.sh/chart: {{ include "homework-app.chart" . }}
{{ include "homework-app.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.app.image.tag | default .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Метки селектора: должны оставаться неизменными при обновлениях.
*/}}
{{- define "homework-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "homework-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Образ веб-контейнера: репозиторий и тег задаются отдельно.
*/}}
{{- define "homework-app.image" -}}
{{- printf "%s:%s" .Values.app.image.repository (.Values.app.image.tag | default .Chart.AppVersion) }}
{{- end }}

{{/*
Имена Redis, повторяющие логику bitnami common.names.fullname.
*/}}
{{- define "homework-app.redis.fullname" -}}
{{- if .Values.redis.fullnameOverride }}
{{- .Values.redis.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default "redis" .Values.redis.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "homework-app.redis.host" -}}
{{- printf "%s-master" (include "homework-app.redis.fullname" .) }}
{{- end }}

{{- define "homework-app.redis.secretName" -}}
{{- default (include "homework-app.redis.fullname" .) .Values.redis.auth.existingSecret }}
{{- end }}
