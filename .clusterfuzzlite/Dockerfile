# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
FROM gcr.io/oss-fuzz-base/base-builder-swift:v1@sha256:5b7366b05698990561532f831468c7be9c538eb5442e1954c450d87ab64d9eec
COPY . $SRC/SwiftCore
COPY .clusterfuzzlite/build.sh $SRC/
WORKDIR $SRC/SwiftCore
