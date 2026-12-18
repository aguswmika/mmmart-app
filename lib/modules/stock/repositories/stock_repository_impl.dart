import 'package:dio/dio.dart';

import '../../../shared/network/api_config.dart';
import '../../../shared/network/api_envelope.dart';
import '../../../shared/network/failure_mapper.dart';
import '../../../shared/result.dart';
import '../entities/product_detail.dart';
import '../entities/product_summary.dart';
import '../entities/variant_ref.dart';
import 'dtos/product_detail_dto.dart';
import 'dtos/product_summary_dto.dart';
import 'dtos/variant_ref_dto.dart';
import 'stock_repository.dart';

class StockRepositoryImpl implements StockRepository {
  StockRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<ProductSummary>>> listProducts() => _get(
    ApiPaths.products,
    (data) => [
      for (final item in data as List<dynamic>)
        ProductSummaryDto.fromJson(item as Map<String, dynamic>).toEntity(),
    ],
  );

  @override
  Future<Result<ProductDetail>> getProduct(String id) => _get(
    ApiPaths.product(Uri.encodeComponent(id)),
    (data) =>
        ProductDetailDto.fromJson(data as Map<String, dynamic>).toEntity(),
  );

  @override
  Future<Result<VariantRef>> findBySku(String sku) => _get(
    ApiPaths.variantBySku(sku.trim()),
    (data) => VariantRefDto.fromJson(data as Map<String, dynamic>).toEntity(),
  );

  Future<Result<T>> _get<T>(String path, T Function(Object? data) parse) async {
    try {
      final response = await _dio.get<Object?>(path);
      final envelope = ApiEnvelope.fromJson(response.data);
      if (envelope.isError) return Err(mapEnvelopeError(envelope));
      return Ok(parse(envelope.data));
    } catch (e) {
      return Err(mapError(e));
    }
  }
}
