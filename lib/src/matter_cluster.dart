//
//    Copyright (c) 2026 Joel Winarske
//
//    Licensed under the Apache License, Version 2.0 (the "License");
//    you may not use this file except in compliance with the License.
//    You may obtain a copy of the License at
//
//        http://www.apache.org/licenses/LICENSE-2.0
//
//    Unless required by applicable law or agreed to in writing, software
//    distributed under the License is distributed on an "AS IS" BASIS,
//    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//    See the License for the specific language governing permissions and
//    limitations under the License.
//

// matter_cluster.dart — Base for typed cluster accessors.

import 'dart:ffi';

/// Base class for typed cluster accessors on an endpoint.
abstract class MatterCluster {
  final Pointer<Void> clientHandle;
  final int nodeId;
  final int endpointId;

  MatterCluster(this.clientHandle, this.nodeId, this.endpointId);
}
