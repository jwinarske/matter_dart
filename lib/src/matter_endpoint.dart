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

// matter_endpoint.dart — Endpoint accessor on a commissioned node.

import 'dart:ffi';

import 'matter_attribute.dart';
import 'matter_node.dart';

/// A specific endpoint on a Matter node.
///
/// Provides access to typed cluster accessors and raw attribute operations.
class MatterEndpoint {
  final Pointer<Void> _clientHandle;
  final int nodeId;
  final int endpointId;

  MatterEndpoint(this._clientHandle, this.nodeId, this.endpointId);

  /// Read any attribute as an [AttributeReport].
  Future<AttributeReport> readAttribute({
    required int clusterId,
    required int attributeId,
  }) async {
    // Delegates to MatterNode — implemented in PR 5
    throw UnimplementedError('readAttribute not yet implemented');
  }
}
