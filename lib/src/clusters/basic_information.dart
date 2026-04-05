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

// basic_information.dart — Basic Information cluster (0x0028) typed accessor.

import '../matter_cluster.dart';

/// Basic Information cluster accessor.
///
/// Provides read-only access to device identification attributes
/// on endpoint 0.
class BasicInformationCluster extends MatterCluster {
  static const clusterId = 0x0028;
  BasicInformationCluster(super.clientHandle, super.nodeId, super.endpointId);

  Future<String> readVendorName() async {
    throw UnimplementedError('readVendorName requires bridge connection');
  }

  Future<int> readVendorId() async {
    throw UnimplementedError('readVendorId requires bridge connection');
  }

  Future<String> readProductName() async {
    throw UnimplementedError('readProductName requires bridge connection');
  }

  Future<int> readProductId() async {
    throw UnimplementedError('readProductId requires bridge connection');
  }

  Future<String> readNodeLabel() async {
    throw UnimplementedError('readNodeLabel requires bridge connection');
  }
}
