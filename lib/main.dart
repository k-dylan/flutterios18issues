import 'dart:async';
import 'dart:developer' as developer;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '网络状态 Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: '网络状态与API调用'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final Connectivity _connectivity = Connectivity();
  final Dio _dio = Dio();
  
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  List<ConnectivityResult> _connectionStatus = [ConnectivityResult.none];
  
  String _apiResponse = '正在加载...';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initConnectivity();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _updateConnectionStatus,
    );
    _fetchApiData();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _dio.close();
    super.dispose();
  }

  Future<void> _initConnectivity() async {
    late List<ConnectivityResult> result;
    try {
      result = await _connectivity.checkConnectivity();
    } catch (e) {
      developer.log('无法获取网络状态: $e', name: 'Connectivity');
      return;
    }
    if (!mounted) return;
    _updateConnectionStatus(result);
  }

  void _updateConnectionStatus(List<ConnectivityResult> result) {
    setState(() {
      _connectionStatus = result;
    });
    developer.log('网络状态变更: $result', name: 'Connectivity');
  }

  Future<void> _fetchApiData() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
      _apiResponse = '正在请求API...';
    });

    try {
      // 使用 JSONPlaceholder 作为测试API
      final response = await _dio.get('https://jsonplaceholder.typicode.com/posts/1');
      
      developer.log('API响应数据: ${response.data}', name: 'API');
      developer.log('状态码: ${response.statusCode}', name: 'API');
      
      if (!mounted) return;
      setState(() {
        _apiResponse = '标题: ${response.data['title']}\n\n'
            '内容: ${response.data['body']}\n\n'
            '用户ID: ${response.data['userId']}';
      });
    } on DioException catch (e) {
      developer.log('API请求错误: ${e.message}', name: 'API', error: e);
      if (!mounted) return;
      setState(() {
        _apiResponse = '请求失败: ${e.message}';
      });
    } catch (e) {
      developer.log('未知错误: $e', name: 'API', error: e);
      if (!mounted) return;
      setState(() {
        _apiResponse = '未知错误: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getNetworkStatusText() {
    if (_connectionStatus.isEmpty || _connectionStatus.contains(ConnectivityResult.none)) {
      return '无网络连接';
    }
    
    final statusList = <String>[];
    if (_connectionStatus.contains(ConnectivityResult.wifi)) {
      statusList.add('WiFi');
    }
    if (_connectionStatus.contains(ConnectivityResult.mobile)) {
      statusList.add('移动数据');
    }
    if (_connectionStatus.contains(ConnectivityResult.ethernet)) {
      statusList.add('以太网');
    }
    if (_connectionStatus.contains(ConnectivityResult.vpn)) {
      statusList.add('VPN');
    }
    if (_connectionStatus.contains(ConnectivityResult.bluetooth)) {
      statusList.add('蓝牙');
    }
    if (_connectionStatus.contains(ConnectivityResult.other)) {
      statusList.add('其他网络');
    }
    
    return statusList.isEmpty ? '未知' : statusList.join(', ');
  }

  IconData _getNetworkIcon() {
    if (_connectionStatus.isEmpty || _connectionStatus.contains(ConnectivityResult.none)) {
      return Icons.signal_wifi_off;
    }
    if (_connectionStatus.contains(ConnectivityResult.wifi)) {
      return Icons.wifi;
    }
    if (_connectionStatus.contains(ConnectivityResult.mobile)) {
      return Icons.signal_cellular_4_bar;
    }
    return Icons.network_check;
  }

  Color _getNetworkColor() {
    if (_connectionStatus.isEmpty || _connectionStatus.contains(ConnectivityResult.none)) {
      return Colors.red;
    }
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 网络状态卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      _getNetworkIcon(),
                      color: _getNetworkColor(),
                      size: 40,
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '当前网络状态',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                        Text(
                          _getNetworkStatusText(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _getNetworkColor(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // API响应区域
            const Text(
              'API 响应信息:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Card(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    _apiResponse,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 刷新按钮
            Center(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _fetchApiData,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(_isLoading ? '加载中...' : '刷新API数据'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}